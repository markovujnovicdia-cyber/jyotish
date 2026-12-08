import Foundation
import Combine
import JyotishCore

/// On-device data and calculations. No networking is used by the iPhone app.
struct Person: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var birthDate: Date
    var latitude: Double
    var longitude: Double
    var timeZone: String
    var birthPlace: String? = nil

    func validate() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw InputError.message("Unesite ime osobe.")
        }
        guard latitude.isFinite, longitude.isFinite, latitude > -90, latitude < 90,
              (-180...180).contains(longitude) else {
            throw InputError.message("Širina mora biti između −90° i 90°, a dužina od −180° do 180°.")
        }
        guard TimeZone(identifier: timeZone) != nil else {
            throw InputError.message("Odaberite valjanu IANA vremensku zonu, primjerice Europe/Zagreb.")
        }
        guard BirthMoment.supportedDates.contains(birthDate) else {
            throw InputError.message("Podržani datumi rođenja su od 1800. do 2398. godine.")
        }
    }
}

enum InputError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let text): return text }
    }
}

@MainActor
final class PersonStore: ObservableObject {
    @Published private(set) var people: [Person] = []
    @Published var storageError: String?
    private let defaults: UserDefaults
    private let key = "people.v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        guard let data = defaults.data(forKey: key) ?? defaults.data(forKey: "people") else { return }
        do {
            let decoded = try JSONDecoder().decode([Person].self, from: data)
            for person in decoded { try person.validate() }
            people = decoded
        } catch {
            storageError = "Spremljene podatke nije moguće otvoriti. Izvorni zapis je sačuvan: \(error.localizedDescription)"
        }
    }

    func save(_ person: Person) throws {
        try person.validate()
        var updated = people
        if let index = updated.firstIndex(where: { $0.id == person.id }) {
            updated[index] = person
        } else {
            updated.append(person)
        }
        try persist(updated)
    }

    func delete(_ id: UUID) throws {
        try persist(people.filter { $0.id != id })
    }

    private func persist(_ updated: [Person]) throws {
        let data = try JSONEncoder().encode(updated)
        defaults.set(data, forKey: key)
        people = updated
        storageError = nil
    }
}

enum CalculationKind: String, Hashable, Sendable {
    case natal, dasha, annual, masa, transit, ashtakavarga, tithi
}

struct CalculationRequest: Hashable, Sendable {
    let person: Person
    let kind: CalculationKind
    let year: Int
    let referenceDate: Date
}

/// One chart's PL9-profile presentation, computed off the UI thread. A monthly
/// chart gets its own report rather than reusing the annual chart's formations.
struct TajikaChartReport: Equatable, Sendable {
    let activeYogas: [TajikaYogaGroup]
    let ithasala: [TajikaRelation]
    let isarapha: [TajikaRelation]

    init(chart: Chart) throws {
        activeYogas = try Tajika.activeYogas(positions: chart.positions, ascendantSign: chart.ascendantSign,
                                            speedConvention: .ephemeris, aspectConvention: .parasharaLight)
        ithasala = try Tajika.ithasala(positions: chart.positions, aspectConvention: .parasharaLight)
        isarapha = try Tajika.isarapha(positions: chart.positions, aspectConvention: .parasharaLight)
    }
}

struct CalculationOutput: Sendable {
    let natal: Chart
    let specialPoints: NatalSpecialPoints?
    let annual: AnnualResult?
    let months: [MasaResult]
    let mahaDashas: [DashaPeriod]
    let currentDashas: [DashaPeriod]
    let transit: Chart?
    let ashtakavarga: AshtakavargaResult?
    let vimshottariYear: VimshottariYearConvention
    let annualTajika: TajikaChartReport?
    let monthlyTajika: [Int: TajikaChartReport]
    let natalShadbala: [ShadbalaRow]?
    let shadbalaError: String?
    let annualStrength: [PlanetaryStrengthRow]
    let monthlyStrength: [Int: [PlanetaryStrengthRow]]
    let usesSwissGeometry: Bool
    var natalSahamas: SahamaAnalysisReport? = nil
    var annualSahamas: SahamaAnalysisReport? = nil
    var monthlySahamas: [Int: SahamaAnalysisReport] = [:]
    var natalYogas: [NatalYogaResult] = []
    var tithiPravesha: TithiPraveshaReport? = nil
}

enum NativeCalculations {
    // The existing ephemeris and PL9 return calculations stay fixed. The
    // expanded Sahama pipeline uses one Balabhadra method, without selectors.
    static let pl9TimeConvention = EphemerisTimeConvention.parasharaLight2000
    static func calculate(_ request: CalculationRequest) throws -> CalculationOutput {
        try Task.checkCancellation()
        let person = request.person
        let timeConvention = pl9TimeConvention
        let vimshottariYear = VimshottariYearConvention.julian
        try person.validate()
        let usesSwissGeometry = abs(person.latitude) > 65
        let natal: Chart
        if usesSwissGeometry {
            natal = try Ephemeris.chartWithSwissGeometry(date: person.birthDate, latitude: person.latitude,
                                                        longitude: person.longitude, nodeConvention: .meanTropicalTrueAyanamsa,
                                                        timeConvention: timeConvention)
        } else {
            natal = try Ephemeris.chart(date: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                                       nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: timeConvention)
        }
        try Task.checkCancellation()
        var special: NatalSpecialPoints?
        var annual: AnnualResult?
        var months: [MasaResult] = []
        var major: [DashaPeriod] = []
        var current: [DashaPeriod] = []
        var transit: Chart?
        var ashtakavarga: AshtakavargaResult?
        var annualTajika: TajikaChartReport?
        var monthlyTajika: [Int: TajikaChartReport] = [:]
        var natalShadbala: [ShadbalaRow]?
        var shadbalaError: String?
        var annualStrength: [PlanetaryStrengthRow] = []
        var monthlyStrength: [Int: [PlanetaryStrengthRow]] = [:]
        var natalSahamas: SahamaAnalysisReport?
        var annualSahamas: SahamaAnalysisReport?
        var monthlySahamas: [Int: SahamaAnalysisReport] = [:]
        var natalYogas: [NatalYogaResult] = []
        var tithiPravesha: TithiPraveshaReport?
        let needsSahamas = [.natal, .annual, .masa].contains(request.kind)
        let natalSahamaContext = needsSahamas ? try sahamaContext(chart: natal, person: person) : nil
        switch request.kind {
        case .natal:
            natalYogas = try NatalYoga.calculate(chart: natal)
            if let context = natalSahamaContext {
                natalSahamas = try SahamaAnalysisEngine.analyze(context: context, natalContext: context,
                                                               frame: .natal, calculateTiming: false)
            }
            special = try SpecialPoints.compute(chart: natal, localDate: BirthMoment.localDateString(person.birthDate, zoneID: person.timeZone), latitude: person.latitude, longitude: person.longitude, timeConvention: timeConvention)
            do {
                natalShadbala = try Shadbala.calculate(chart: natal, latitude: person.latitude,
                                                      longitude: person.longitude, timeConvention: timeConvention)
            } catch {
                shadbalaError = error.localizedDescription
            }
        case .dasha:
            guard request.referenceDate >= person.birthDate else {
                throw InputError.message("Za pregled daša odaberite datum nakon rođenja.")
            }
            guard let moon = natal.positions["Mjesec"] else { throw InputError.message("Nedostaje položaj Mjeseca.") }
            let years = max(120, request.referenceDate.timeIntervalSince(person.birthDate) / (86400 * vimshottariYear.daysPerYear) + 1)
            major = try Dasha.mahadashas(moonLongitude: moon.longitude, birthDate: person.birthDate, yearsToCover: years, yearConvention: vimshottariYear)
            current = try Dasha.currentFiveLevels(moonLongitude: moon.longitude, birthDate: person.birthDate, at: request.referenceDate, yearConvention: vimshottariYear)
        case .annual, .masa:
            annual = try Annual.calculate(
                birthDate: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                year: request.year, birthTimeZone: TimeZone(identifier: person.timeZone)!,
                tajikaConvention: .parasharaLight, muddaYearConvention: .fixedGregorianYear,
                sahamsConvention: .parasharaLight, nodeConvention: .meanTropicalTrueAyanamsa,
                timeConvention: timeConvention, varsheshwaraConvention: .parasharaLight,
                panchavargiyaConvention: .tajika, muddaCoverage: .completeFinalPeriod
            )
            try Task.checkCancellation()
            if let annual {
                annualTajika = try TajikaChartReport(chart: annual.chart)
                annualStrength = try PlanetaryStrength.calculate(chart: annual.chart, isDaytime: annual.isDay)
                let context = try sahamaContext(chart: annual.chart, person: person,
                    yearLord: annual.varsheshwara.winner?.planet, munthaLord: annual.munthaLord,
                    isDay: annual.isDay)
                annualSahamas = try SahamaAnalysisEngine.analyze(context: context,
                    natalContext: natalSahamaContext, frame: .annual, periodEnd: annual.nextReturnDate,
                    periods: annual.muddaDasha)
            }
            if let annual, let sun = natal.positions["Sunce"] {
                let allMonths = try Annual.masa(natalSunLongitude: sun.longitude, annualJulianDay: annual.chart.julianDay, latitude: person.latitude, longitude: person.longitude,
                                         nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: timeConvention,
                                         annualContext: annual)
                var activations: [String: [SahamaMonthlyActivation]] = [:]
                for month in allMonths {
                    try Task.checkCancellation()
                    let context = try sahamaContext(chart: month.chart, person: person,
                        yearLord: annual.varsheshwara.winner?.planet, munthaLord: month.munthaLord)
                    let monthlyValues = SahamaCalculator.calculate(context: context)
                    let annualValues = Dictionary(uniqueKeysWithValues: (annualSahamas?.rows ?? []).map { ($0.id, $0) })
                    for value in monthlyValues {
                        guard let monthlyLongitude = value.longitude,
                              let annualRow = annualValues[value.id], let annualLongitude = annualRow.calculation.longitude,
                              let annualLord = annualRow.lord else { continue }
                        let monthlyLord = Astro.signLords[Int(monthlyLongitude / 30)]
                        guard let yearLordPoint = month.chart.positions[annualLord],
                              let monthLordPoint = month.chart.positions[monthlyLord] else { continue }
                        activations[value.id, default: []].append(SahamaMonthlyActivation(
                            monthNumber: month.monthNumber, date: month.returnDate,
                            monthlyLongitude: monthlyLongitude, annualLongitude: annualLongitude,
                            annualLord: annualLord, monthlyLord: monthlyLord,
                            annualLordHouse: Astro.house(sign: yearLordPoint.signIndex, ascendantSign: month.chart.ascendantSign),
                            monthlyLordHouse: Astro.house(sign: monthLordPoint.signIndex, ascendantSign: month.chart.ascendantSign),
                            annualLordLongitude: yearLordPoint.longitude, monthlyLordLongitude: monthLordPoint.longitude,
                            annualPointAspects: try SahamaAspectEngine.analyze(positions: month.chart.positions,
                                targetLongitude: annualLongitude, targetLord: annualLord)))
                    }
                }
                annualSahamas?.monthlyActivations = activations
                if request.kind == .masa { months = allMonths }
                for (index, month) in months.enumerated() {
                    try Task.checkCancellation()
                    monthlyTajika[month.monthNumber] = try TajikaChartReport(chart: month.chart)
                    monthlyStrength[month.monthNumber] = try PlanetaryStrength.calculate(
                        chart: month.chart, isDaytime: Varsheshwara.parasharaLightDaytime(chart: month.chart))
                    let context = try sahamaContext(chart: month.chart, person: person,
                        yearLord: annual.varsheshwara.winner?.planet, munthaLord: month.munthaLord)
                    var report = try SahamaAnalysisEngine.analyze(context: context,
                        natalContext: natalSahamaContext, frame: .monthly,
                        periodEnd: index + 1 < months.count ? months[index + 1].returnDate : annual.nextReturnDate,
                        annualReport: annualSahamas, calculateTiming: false)
                    report.monthlyActivations = activations
                    monthlySahamas[month.monthNumber] = report
                }
            }
        case .transit:
            if usesSwissGeometry {
                transit = try Ephemeris.chartWithSwissGeometry(date: request.referenceDate, latitude: person.latitude,
                                                              longitude: person.longitude, nodeConvention: .meanTropicalTrueAyanamsa,
                                                              timeConvention: timeConvention)
            } else {
                transit = try Ephemeris.chart(date: request.referenceDate, latitude: person.latitude, longitude: person.longitude,
                                              nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: timeConvention)
            }
        case .ashtakavarga:
            ashtakavarga = try Ashtakavarga.calculate(chart: natal)
        case .tithi:
            tithiPravesha = try TithiPravesha.calculate(birthDate: person.birthDate,
                latitude: person.latitude, longitude: person.longitude,
                referenceDate: request.referenceDate, birthTimeZone: TimeZone(identifier: person.timeZone)!,
                timeConvention: timeConvention, nodeConvention: .meanTropicalTrueAyanamsa)
        }
        try Task.checkCancellation()
        return CalculationOutput(natal: natal, specialPoints: special, annual: annual, months: months, mahaDashas: major, currentDashas: current, transit: transit, ashtakavarga: ashtakavarga, vimshottariYear: vimshottariYear,
                                 annualTajika: annualTajika, monthlyTajika: monthlyTajika,
                                 natalShadbala: natalShadbala, shadbalaError: shadbalaError,
                                 annualStrength: annualStrength, monthlyStrength: monthlyStrength,
                                 usesSwissGeometry: usesSwissGeometry && [.natal, .transit, .ashtakavarga].contains(request.kind),
                                 natalSahamas: natalSahamas, annualSahamas: annualSahamas, monthlySahamas: monthlySahamas,
                                 natalYogas: natalYogas, tithiPravesha: tithiPravesha)
    }

    private static func sahamaContext(chart: Chart, person: Person, yearLord: String? = nil,
                                      munthaLord: String? = nil, isDay: Bool? = nil) throws -> SahamaChartContext {
        let cusps = try abs(person.latitude) > 65
            ? Ephemeris.sripatiCuspsWithSwissGeometry(julianDay: chart.julianDay, latitude: person.latitude,
                                                     longitude: person.longitude, timeConvention: pl9TimeConvention)
            : Ephemeris.sripatiCusps(julianDay: chart.julianDay, latitude: person.latitude,
                                     longitude: person.longitude, timeConvention: pl9TimeConvention)
        return try SahamaChartContext(chart: chart,
            isDay: isDay ?? Varsheshwara.parasharaLightDaytime(chart: chart),
            latitude: person.latitude, longitude: person.longitude, houseCusps: cusps,
            yearLord: yearLord, munthaLord: munthaLord)
    }
}

@MainActor
final class CalculationModel: ObservableObject {
    @Published private(set) var output: CalculationOutput?
    @Published private(set) var outputRequest: CalculationRequest?
    @Published private(set) var error: String?
    @Published private(set) var isLoading = false
    private var generation = UUID()

    func calculate(_ request: CalculationRequest) async {
        let token = UUID()
        generation = token
        output = nil
        outputRequest = nil
        error = nil
        isLoading = true
        let work = Task.detached(priority: .userInitiated) {
            try NativeCalculations.calculate(request)
        }
        do {
            let result = try await withTaskCancellationHandler(operation: { try await work.value }, onCancel: { work.cancel() })
            guard !Task.isCancelled, generation == token else { return }
            outputRequest = request
            output = result
        } catch is CancellationError {
            // A newer selection owns the visible result.
        } catch {
            guard !Task.isCancelled, generation == token else { return }
            self.error = error.localizedDescription
        }
        if generation == token { isLoading = false }
    }
}

/// One committed review instant for every dated screen. Year and month are
/// resolved together before the UI is allowed to request a calculation.
@MainActor
final class ReviewPeriodModel: ObservableObject {
    @Published private(set) var selection: SolarPeriodSelection?
    @Published private(set) var referenceDate: Date
    @Published private(set) var error: String?
    @Published private(set) var isLoading = false
    private var committedPerson: Person?
    private var generation = UUID()
    private var pendingWork: Task<SolarPeriodSelection, Error>?

    init(referenceDate: Date = .now) {
        self.referenceDate = referenceDate
    }

    func isReady(for person: Person) -> Bool {
        !isLoading && error == nil && selection != nil && committedPerson == person
    }

    func selectDate(_ date: Date, for person: Person) async {
        await select(.date(date), for: person)
    }

    func selectYear(_ year: Int, for person: Person) async {
        await select(.year(year), for: person)
    }

    func selectMonth(_ month: Int, for person: Person) async {
        await select(.month(month), for: person)
    }

    private enum Change: Sendable {
        case date(Date), year(Int), month(Int)
    }

    private func select(_ change: Change, for person: Person) async {
        guard !Task.isCancelled else { return }
        let token = UUID()
        generation = token
        pendingWork?.cancel()
        let previous = committedPerson == person ? selection : nil
        let anchor = referenceDate
        error = nil
        isLoading = true
        let work = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            try person.validate()
            guard let zone = TimeZone(identifier: person.timeZone) else {
                throw InputError.message("Nepoznata vremenska zona.")
            }
            func clamped(_ date: Date) throws -> Date {
                guard date.timeIntervalSince1970.isFinite else {
                    throw InputError.message("Odaberite valjan datum pregleda.")
                }
                let earliest = max(person.birthDate, BirthMoment.supportedDates.lowerBound)
                return min(max(date, earliest), BirthMoment.supportedDates.upperBound)
            }
            func resolve(_ date: Date) throws -> SolarPeriodSelection {
                try SolarPeriod.resolve(referenceDate: clamped(date), birthDate: person.birthDate,
                    latitude: person.latitude, longitude: person.longitude, birthTimeZone: zone,
                    timeConvention: NativeCalculations.pl9TimeConvention)
            }
            let result: SolarPeriodSelection
            switch change {
            case .date(let date):
                result = try resolve(date)
            case .year(let year):
                let current = try previous ?? resolve(anchor)
                result = try SolarPeriod.select(year: year, monthNumber: current.monthNumber,
                    birthDate: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                    birthTimeZone: zone, timeConvention: NativeCalculations.pl9TimeConvention)
            case .month(let month):
                let current = try previous ?? resolve(anchor)
                result = try SolarPeriod.select(year: current.year, monthNumber: month,
                    birthDate: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                    birthTimeZone: zone, timeConvention: NativeCalculations.pl9TimeConvention)
            }
            try Task.checkCancellation()
            return result
        }
        pendingWork = work
        defer {
            if generation == token {
                pendingWork = nil
                isLoading = false
            }
        }
        do {
            let result = try await withTaskCancellationHandler(operation: { try await work.value },
                                                             onCancel: { work.cancel() })
            guard !Task.isCancelled, generation == token else { return }
            // Readiness stays false through both published writes, so a
            // calculation cannot observe a new date with an old year/month.
            selection = result
            referenceDate = result.referenceDate
            committedPerson = person
        } catch is CancellationError {
            // A newer change owns the visible selection and loading state.
        } catch {
            guard !Task.isCancelled, generation == token else { return }
            self.error = error.localizedDescription
        }
    }
}
