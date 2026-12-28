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
    private var key = "people.v3"
    private var blocked = false
    private var sourceKey: String?
    private var original: Data?
    private var extraFields: [UUID: [String: Any]] = [:]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let active = defaults.string(forKey: "people.active"), active.hasPrefix("people.recovered.") {
            key = active
        }
        guard let source = [key, "people.v2", "people"].first(where: { defaults.object(forKey: $0) != nil }) else { return }
        sourceKey = source
        original = defaults.data(forKey: source)
        guard let data = original, let rows = try? JSONSerialization.jsonObject(with: data) as? [Any] else {
            blocked = true
            storageError = "Zapis osoba nije čitljiv. Spremanje je zaključano. Sačuvan je izvornik."
            return
        }
        var ids = Set<UUID>()
        for row in rows {
            guard let p = try? Self.decode(row), ids.insert(p.id).inserted else { continue }
            if var fields = row as? [String: Any] {
                for name in ["id","name","birthDate","latitude","longitude","timeZone","birthPlace"] {
                    fields.removeValue(forKey: name)
                }
                // Keep notes, flags and other unknown profile metadata. Do not
                // copy retired calculation results into a new save or export.
                fields = fields.filter { !Self.isRetiredField($0.key) }
                if !fields.isEmpty { extraFields[p.id] = fields }
            }
            people.append(p)
        }
        blocked = people.count != rows.count
        if blocked {
            storageError = "Izdvojeno je \(people.count) od \(rows.count) osoba. Izvornik je zaključan."
        } else if source != key {
            do { try persist(people) } catch { storageError = error.localizedDescription }
        }
    }

    private static func isRetiredField(_ key: String) -> Bool {
        let name = key.lowercased().filter(\.isLetter)
        return name.hasPrefix("tithi") || name.hasPrefix("planetaryhora")
            || name.hasPrefix("planetaryhour")
            || ["hora", "horas", "horalord", "horastart", "horaend", "horaschedule",
                "horahours", "dailyhoras", "currenthora", "horabala"].contains(name)
    }

    var selectedID: UUID? {
        get {
            let saved = defaults.string(forKey: "selectedPersonID") ?? defaults.string(forKey: "selectedID")
            if let id = saved.flatMap(UUID.init(uuidString:)), people.contains(where: { $0.id == id }) {
                return id
            }
            return people.first?.id
        }
        set {
            guard !blocked else { return }
            defaults.set(newValue?.uuidString, forKey: "selectedPersonID")
        }
    }

    var selectedScreen: Screen {
        get {
            let saved = defaults.object(forKey: "selectedScreen") ?? defaults.object(forKey: "lastScreen")
            return Screen.restore(saved)
        }
        set { defaults.set(newValue.id, forKey: "selectedScreen") }
    }

    private static func decode(_ row: Any) throws -> Person {
        guard let object = row as? [String: Any] else { throw InputError.message("Nečitljiva osoba.") }
        let person = try JSONDecoder().decode(Person.self, from: JSONSerialization.data(withJSONObject: object))
        try person.validate()
        return person
    }

    var recoveryData: Data? { blocked ? original : nil }
    private func encode(_ persons: [Person]) throws -> Data {
        let data = try JSONEncoder().encode(persons)
        guard !extraFields.isEmpty else { return data }
        guard var rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw InputError.message("Nije moguće sačuvati dodatna polja osoba.")
        }
        for (index, person) in persons.enumerated() {
            if let extras = extraFields[person.id] { rows[index].merge(extras) { known, _ in known } }
        }
        let merged = try JSONSerialization.data(withJSONObject: rows, options: [.sortedKeys])
        guard try JSONDecoder().decode([Person].self, from: merged) == persons else {
            throw InputError.message("Provjera zapisa osoba nije uspjela.")
        }
        return merged
    }

    func exportValid() throws -> Data { try encode(people) }

    func recover() throws {
        guard blocked, !people.isEmpty, let data = original, let sourceKey,
              defaults.data(forKey: sourceKey) == data else { throw InputError.message("Oporavak nije moguć.") }
        let backup = "people.backup." + UUID().uuidString
        defaults.set(data, forKey: backup)
        guard defaults.data(forKey: backup) == data else { throw InputError.message("Kopija nije potvrđena.") }
        // Never overwrite the damaged key, including damaged v3 data.
        let destination = "people.recovered." + UUID().uuidString
        let valid = try exportValid()
        defaults.set(valid, forKey: destination)
        guard defaults.data(forKey: destination) == valid else { throw InputError.message("Provjera oporavka nije uspjela.") }
        defaults.set(destination, forKey: "people.active")
        key = destination
        self.sourceKey = destination
        original = valid
        blocked = false
        storageError = nil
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
        guard !blocked, defaults.data(forKey: key) == (sourceKey == key ? original : nil) else {
            throw InputError.message("Spremanje je zaključano radi zaštite izvornih podataka.")
        }
        let data = try encode(updated)
        defaults.set(data, forKey: key)
        guard defaults.data(forKey: key) == data else { throw InputError.message("Spremanje osoba nije potvrđeno.") }
        sourceKey = key
        original = data
        let ids = Set(updated.map(\.id))
        extraFields = extraFields.filter { ids.contains($0.key) }
        people = updated
        storageError = nil
    }
}

enum CalculationKind: String, Hashable, Sendable {
    case natal, dasha, annual, masa, transit, ashtakavarga, jaimini
}

enum Screen: String, CaseIterable, Identifiable, Sendable {
    case natal = "Karte", dasha = "Daše", annual = "Varshaphala", masa = "Māsa Praveša"
    case transit = "Tranziti", ashtakavarga = "Aštakavarga", sahamas = "Sahame", jaimini = "Jaimini"

    // Stable identifiers are independent of titles and tab order. An old index,
    // a removed module or a malformed value must never select a new command.
    var id: String { kind?.rawValue ?? "sahamas" }
    var accessibilityKey: String { id }

    static func restore(_ value: Any?) -> Screen {
        guard let name = value as? String else { return .natal }
        switch name {
        case "Masa Praveša": return .masa
        case "Ashtakavarga": return .ashtakavarga
        default: return allCases.first { $0.id == name || $0.rawValue == name } ?? .natal
        }
    }

    var symbol: String {
        switch self {
        case .natal: return "square.on.square"
        case .dasha: return "timeline.selection"
        case .annual: return "sun.max"
        case .masa: return "calendar"
        case .transit: return "globe.europe.africa"
        case .ashtakavarga: return "chart.bar.xaxis"
        case .sahamas: return "list.bullet.rectangle"
        case .jaimini: return "circle.hexagongrid"
        }
    }

    var kind: CalculationKind? {
        switch self {
        case .natal: return .natal
        case .dasha: return .dasha
        case .annual: return .annual
        case .masa: return .masa
        case .transit: return .transit
        case .ashtakavarga: return .ashtakavarga
        case .sahamas: return nil
        case .jaimini: return .jaimini
        }
    }
}

struct CalculationRequest: Hashable, Sendable {
    let person: Person
    let kind: CalculationKind
    let year: Int
    let referenceDate: Date
    var sahamaMonth: Int? = nil
}

struct TajikaChartReport: Equatable, Sendable {
    struct Pair: Identifiable, Equatable, Sendable {
        let relation: TajikaRelation
        let details: [String]
        let labels: [String]
        var id: String { relation.id }
    }
    let pairs: [Pair]
    let global: [String]

    init(chart: Chart, isDay: Bool) throws {
        var context = SahamaChartContext(chart: chart, isDay: isDay)
        context.lunarIngress = try? Ephemeris.nextLunarIngress(chart: chart)
        try Task.checkCancellation()
        var rows: [Pair] = []
        var general: [String] = []
        func description(_ p: PlanetPosition) -> String {
            let houses = (1...12).filter { Astro.signLords[(chart.ascendantSign + $0 - 1) % 12] == p.name }
            return "\(p.name) · \(AstroMath.position(p.longitude)) · \(String(format: "%.5f", p.speed))°/dan · vlada kućama " + houses.map(String.init).joined(separator: ", ")
        }
        for (i, name) in Tajika.planets.enumerated() {
            let checks = SahamaYogaEngine.evaluate(context: context, sahamaLord: name)
            if i == 0 { general = checks.filter { $0.counterpart == nil && $0.isConfirmedActive && $0.participants.count == 7 }.map(\.name) }
            for check in checks where check.counterpart == nil && check.isConfirmedActive && check.participants.count == 1 {
                let chapter = check.sourceReferences.first?.chapter ?? "3"
                general.append("\(name) · \(check.name) · Hāyanaratna \(chapter) · " + (check.note ?? ""))
            }
            guard let a = chart.positions[name] else { throw TajikaError.missingPlanet(name) }
            for other in Tajika.planets.dropFirst(i + 1) {
                guard let b = chart.positions[other] else { throw TajikaError.missingPlanet(other) }
                let r = try Tajika.relation(a, b)
                let active = checks.filter { $0.counterpart == other && $0.isConfirmedActive }
                guard r.aspect != nil || !active.isEmpty else { continue }
                var details = [description(a), description(b)]
                details.append(r.isExact ? "Egzaktno" : r.isApplying ? "Približavanje" : r.isSeparating ? "Udaljavanje" : "Bez relativnog gibanja prema aspektu")
                if r.aspect != nil && !r.withinOrb { details.append("Izvan zajedničkog orbisa") }
                for check in active {
                    let source = check.sourceReferences.first?.chapter ?? "3"
                    let helper = check.helpers.joined(separator: ", ")
                    details.append("\(check.name) \(helper) · Hāyanaratna \(source)\n" + (check.note ?? ""))
                }
                rows.append(Pair(relation: r, details: details, labels: active.map(\.name)))
            }
        }
        pairs = rows
        global = general
    }
}

/// Resolved off the main thread for each requested chart. A house calculation
/// failure never changes the original zodiac or blocks the other reports.
enum BhavaReport: Sendable {
    case calculated(BhavaChalit)
    case unavailable(String)

    init(chart: Chart, person: Person) {
        do {
            self = .calculated(try BhavaChalit(chart: chart, latitude: person.latitude,
                                              longitude: person.longitude))
        } catch {
            self = .unavailable(error.localizedDescription)
        }
    }

    var layout: BhavaChalit? {
        if case .calculated(let layout) = self { return layout }
        return nil
    }
}

struct CalculationOutput: Sendable {
    var bhavas: [Double: BhavaReport] = [:]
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
    var sahamas: [SahamaCalculation] = []
    var sahamaDay = false
    var natalYogas: [NatalYogaResult] = []
    var jaimini: Jaimini? = nil
}

enum NativeCalculations {
    static let timeModel = EphemerisTimeConvention.currentSwiss
    static func calculate(_ request: CalculationRequest) throws -> CalculationOutput {
        try Task.checkCancellation()
        let person = request.person
        let timeConvention = timeModel
        let vimshottariYear = VimshottariYearConvention.julian
        try person.validate()
        let natal = try Ephemeris.chart(date: person.birthDate, latitude: person.latitude, longitude: person.longitude)
        try Task.checkCancellation()
        var bhavas: [Double: BhavaReport] = [:]
        func addBhavas(_ chart: Chart) {
            bhavas[chart.julianDay] = BhavaReport(chart: chart, person: person)
        }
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
        var sahamas: [SahamaCalculation] = []
        var sahamaDay = false
        var natalYogas: [NatalYogaResult] = []
        var jaimini: Jaimini?
        func lots(_ chart: Chart) throws {
            let context = try sahamaContext(chart: chart, person: person)
            sahamaDay = context.isDay
            sahamas = SahamaCalculator.calculate(context: context)
        }
        switch request.kind {
        case .natal:
            addBhavas(natal)
            natalYogas = try NatalYoga.calculate(chart: natal)
            if request.sahamaMonth != nil { try lots(natal) }
            special = try SpecialPoints.compute(chart: natal, localDate: BirthMoment.localDateString(person.birthDate, zoneID: person.timeZone), latitude: person.latitude, longitude: person.longitude, timeZone: TimeZone(identifier: person.timeZone), timeConvention: timeConvention)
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
            let elapsed = try Dasha.lunarTimeFraction(chart: natal)
            major = try Dasha.mahadashas(moonLongitude: moon.longitude, birthDate: person.birthDate, elapsedFraction: elapsed, yearsToCover: years, yearConvention: vimshottariYear)
            current = try Dasha.currentFiveLevels(moonLongitude: moon.longitude, birthDate: person.birthDate, elapsedFraction: elapsed, at: request.referenceDate, yearConvention: vimshottariYear)
        case .annual, .masa:
            annual = try Annual.calculate(
                birthDate: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                year: request.year, birthTimeZone: TimeZone(identifier: person.timeZone)!,
                timeConvention: timeConvention
            )
            try Task.checkCancellation()
            if let annual {
                addBhavas(annual.chart)
                annualTajika = try TajikaChartReport(chart: annual.chart, isDay: annual.isDay)
                annualStrength = try PlanetaryStrength.calculate(chart: annual.chart, isDaytime: annual.isDay)
                if request.kind == .annual && request.sahamaMonth != nil { try lots(annual.chart) }
            }
            if request.kind == .masa, let annual, let sun = natal.positions["Sunce"] {
                let allMonths = try Annual.masa(natalSunLongitude: sun.longitude, annualJulianDay: annual.chart.julianDay, latitude: person.latitude, longitude: person.longitude,
                                         nodeConvention: .swissSidereal, timeConvention: timeConvention,
                                         annualContext: annual)
                months = allMonths
                for month in months {
                    try Task.checkCancellation()
                    addBhavas(month.chart)
                    let day = try Ephemeris.isDaytime(julianDay: month.chart.julianDay, latitude: person.latitude, longitude: person.longitude)
                    monthlyTajika[month.monthNumber] = try TajikaChartReport(chart: month.chart, isDay: day)
                    monthlyStrength[month.monthNumber] = try PlanetaryStrength.calculate(chart: month.chart, isDaytime: day)
                    if request.sahamaMonth == month.monthNumber { try lots(month.chart) }
                }
            }
        case .transit:
            transit = try Ephemeris.chart(date: request.referenceDate, latitude: person.latitude, longitude: person.longitude)
        case .ashtakavarga:
            ashtakavarga = try Ashtakavarga.calculate(chart: natal)
        case .jaimini:
            jaimini = Jaimini(chart: natal)
        }
        try Task.checkCancellation()
        return CalculationOutput(bhavas: bhavas, natal: natal, specialPoints: special, annual: annual, months: months, mahaDashas: major, currentDashas: current, transit: transit, ashtakavarga: ashtakavarga, vimshottariYear: vimshottariYear,
                                 annualTajika: annualTajika, monthlyTajika: monthlyTajika,
                                 natalShadbala: natalShadbala, shadbalaError: shadbalaError,
                                 annualStrength: annualStrength, monthlyStrength: monthlyStrength,
                                 sahamas: sahamas, sahamaDay: sahamaDay,
                                 natalYogas: natalYogas, jaimini: jaimini)
    }

    private static func sahamaContext(chart: Chart, person: Person, yearLord: String? = nil,
                                      munthaLord: String? = nil, isDay: Bool? = nil) throws -> SahamaChartContext {
        let cusps = try Ephemeris.sripatiCusps(julianDay: chart.julianDay, latitude: person.latitude,
                                     longitude: person.longitude, timeConvention: timeModel)
        return try SahamaChartContext(chart: chart,
            isDay: isDay ?? Ephemeris.isDaytime(julianDay: chart.julianDay, latitude: person.latitude, longitude: person.longitude),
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
        guard !Task.isCancelled else { return }
        let token = UUID()
        generation = token
        output = nil
        outputRequest = nil
        error = nil
        isLoading = true
        defer { if generation == token { isLoading = false } }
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

    // A natal review needs only the instant. Invalidate pending solar work
    // synchronously so it cannot roll the date back after changing tabs.
    func selectNonSolarDate(_ date: Date, for person: Person) {
        guard date.timeIntervalSince1970.isFinite else { return }
        let instant = min(max(date, person.birthDate), BirthMoment.supportedDates.upperBound)
        generation = UUID()
        pendingWork?.cancel()
        pendingWork = nil
        if committedPerson != person || selection?.referenceDate != instant {
            selection = nil
            committedPerson = nil
        }
        referenceDate = instant
        error = nil
        isLoading = false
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
                    timeConvention: NativeCalculations.timeModel)
            }
            let result: SolarPeriodSelection
            switch change {
            case .date(let date):
                result = try resolve(date)
            case .year(let year):
                let current = try previous ?? resolve(anchor)
                result = try SolarPeriod.select(year: year, monthNumber: current.monthNumber,
                    birthDate: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                    birthTimeZone: zone, timeConvention: NativeCalculations.timeModel)
            case .month(let month):
                let current = try previous ?? resolve(anchor)
                result = try SolarPeriod.select(year: current.year, monthNumber: month,
                    birthDate: person.birthDate, latitude: person.latitude, longitude: person.longitude,
                    birthTimeZone: zone, timeConvention: NativeCalculations.timeModel)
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
            if case .date(let date) = change, date.timeIntervalSince1970.isFinite {
                referenceDate = min(max(date, person.birthDate), BirthMoment.supportedDates.upperBound)
                selection = nil
                committedPerson = nil
            }
            self.error = "Solarno razdoblje · " + error.localizedDescription
        }
    }
}
