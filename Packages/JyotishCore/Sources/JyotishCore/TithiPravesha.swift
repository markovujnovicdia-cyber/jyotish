import Foundation

public enum TithiPraveshaError: Error, LocalizedError, Equatable {
    case invalidInput(String)
    case unbracketedReturn
    case invalidCycle
    public var errorDescription: String? {
        switch self {
        case .invalidInput(let message): return message
        case .unbracketedReturn: return "Tithi povratak nije pronađen unutar provjerenog raspona."
        case .invalidCycle: return "Godišnji i mjesečni Tithi povratci nisu pravilno poredani."
        }
    }
}

public struct TithiPhase: Codable, Equatable, Sendable {
    /// One-based phase number across both halves of the lunation.
    public let number: Int
    public let name: String
    public let paksha: String
    public let numberInPaksha: Int
    public let fractionElapsed: Double
    public let elongation: Double
    /// Literal meaning of the traditional fivefold category; not a prediction.
    public let shortMeaning: String
    public let lord: String

    public static func at(moonLongitude: Double, sunLongitude: Double) throws -> TithiPhase {
        guard moonLongitude.isFinite, sunLongitude.isFinite else {
            throw TithiPraveshaError.invalidInput("Dužine Sunca i Mjeseca moraju biti konačne.")
        }
        // Normalize separately so two finite, very large inputs cannot
        // overflow their subtraction and later trap during Int conversion.
        let angle = Astro.normalize(Astro.normalize(moonLongitude) - Astro.normalize(sunLongitude))
        let index = min(Int(angle / 12), 29)
        let halfIndex = index % 15
        let names = ["Pratipada", "Dvitiya", "Tritiya", "Chaturthi", "Panchami",
                     "Shashthi", "Saptami", "Ashtami", "Navami", "Dashami",
                     "Ekadashi", "Dvadashi", "Trayodashi", "Chaturdashi"]
        // Hāyanaratna 1.7, p129 note58: nandā, bhadrā, jayā, riktā, pūrṇā
        // repeat three times in each half-month. Translate their literal names,
        // without turning the category into a uniform good/bad event forecast.
        let meanings = ["Nanda · radost", "Bhadra · dobrobit", "Jaya · pobjeda",
                        "Rikta · praznina", "Purna · punoća"]
        return TithiPhase(number: index + 1,
            name: halfIndex == 14 ? (index < 15 ? "Purnima" : "Amavasya") : names[halfIndex],
            paksha: index < 15 ? "Shukla" : "Krishna", numberInPaksha: halfIndex + 1,
            fractionElapsed: (angle - Double(index) * 12) / 12,
            elongation: angle, shortMeaning: meanings[halfIndex % 5],
            lord: try TithiLord.planet(number: index + 1))
    }
}

public struct TithiReturn: Sendable, Identifiable {
    public let monthNumber: Int
    public let date: Date
    public let chart: Chart
    public let phase: TithiPhase
    public let horaLord: String?
    public let horaError: String?
    public var id: Int { monthNumber }
}

public struct TithiPraveshaReport: Sendable {
    public let natal: TithiPhase
    public let natalHoraLord: String?
    public let natalHoraError: String?
    /// Nominal return year, using the birth's local calendar date as anchor.
    public let annualYear: Int
    public let annual: TithiReturn
    public let nextAnnualDate: Date
    public let months: [TithiReturn]
    public let activeMonthNumber: Int
    public let referenceDate: Date
}

/// A single first-after-sign-ingress convention: the first exact recurrence of
/// natal Moon−Sun elongation after the Sun enters its natal sidereal sign.
/// This follows the documented search direction of the existing PL9
/// reconstruction (ganaka, panchanga/tithiPravesh.ts), but solves the phase
/// precisely instead of asserting parity with its three-step approximation.
/// Annual selection uses the cycle containing the supplied review instant,
/// never the system clock or a mean-age shortcut. Every intervening lunation
/// is retained, including the thirteenth month when present.
public enum TithiPravesha {
    public static func calculate(
        birthDate: Date, latitude: Double, longitude: Double, referenceDate: Date,
        birthTimeZone: TimeZone = TimeZone(secondsFromGMT: 0)!,
        timeConvention: EphemerisTimeConvention = .parasharaLight2000,
        nodeConvention: LunarNodeConvention = .meanTropicalTrueAyanamsa
    ) throws -> TithiPraveshaReport {
        guard birthDate.timeIntervalSince1970.isFinite, referenceDate.timeIntervalSince1970.isFinite,
              BirthMoment.supportedDates.contains(birthDate),
              BirthMoment.supportedDates.contains(referenceDate), referenceDate >= birthDate,
              latitude.isFinite, longitude.isFinite, abs(latitude) < 90,
              (-180...180).contains(longitude) else {
            throw TithiPraveshaError.invalidInput("Datum pregleda mora biti nakon rođenja, uz podržani datum i koordinate.")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = birthTimeZone
        let birth = calendar.dateComponents([.year, .month, .day], from: birthDate)
        let birthYear = birth.year!
        let evaluator = Evaluator(timeConvention: timeConvention, nodeConvention: nodeConvention)
        let natalPositions = try evaluator.positions(Ephemeris.julianDay(date: birthDate))
        let natalSun = natalPositions["Sunce"]!.longitude
        let natal = try TithiPhase.at(moonLongitude: natalPositions["Mjesec"]!.longitude,
                                     sunLongitude: natalSun)
        func chartAt(_ date: Date) throws -> Chart {
            try abs(latitude) > 65
                ? Ephemeris.chartWithSwissGeometry(date: date, latitude: latitude, longitude: longitude,
                    nodeConvention: nodeConvention, timeConvention: timeConvention)
                : Ephemeris.chart(date: date, latitude: latitude, longitude: longitude,
                    nodeConvention: nodeConvention, timeConvention: timeConvention)
        }
        func hora(_ chart: Chart) throws -> (lord: String?, error: String?) {
            do {
                return (try PanchangaHora.calculate(chart: chart, latitude: latitude,
                    longitude: longitude, timeZone: birthTimeZone,
                    timeConvention: timeConvention).lord, nil)
            } catch is CancellationError { throw CancellationError() }
            catch { return (nil, error.localizedDescription) }
        }
        let natalHora = try hora(chartAt(birthDate))
        let natalSignStart = floor(natalSun / 30) * 30
        var annualCache: [Int: Double] = [:]
        func returnJD(_ year: Int) throws -> Double {
            if let cached = annualCache[year] { return cached }
            guard (1800...2399).contains(year) else { throw TithiPraveshaError.invalidCycle }
            let solar = try Annual.solarReturn(natalSunLongitude: natalSun, targetYear: year,
                birthMonth: birth.month!, birthDay: birth.day!, timeConvention: timeConvention)
            let ingress = try evaluator.solarIngress(target: natalSignStart, near: solar)
            var result = try evaluator.firstPhaseReturn(target: natal.elongation, onOrAfter: ingress)
            let birthJD = Ephemeris.julianDay(date: birthDate)
            if year == birthYear && abs(result - birthJD) < Evaluator.boundaryTolerance {
                result = birthJD
            }
            annualCache[year] = result
            return result
        }
        var year = max(birthYear, min(2398, calendar.component(.year, from: referenceDate)))
        var annualJD = try returnJD(year)
        // The birth-year return can precede birth under this convention. That
        // does not change the natal chart or admit a review date before birth.
        while referenceDate < Ephemeris.date(julianDay: annualJD) && year > birthYear {
            year -= 1
            annualJD = try returnJD(year)
        }
        var nextAnnualJD = try returnJD(year + 1)
        while referenceDate >= Ephemeris.date(julianDay: nextAnnualJD) {
            year += 1
            guard year <= 2398 else { throw TithiPraveshaError.invalidCycle }
            annualJD = nextAnnualJD
            nextAnnualJD = try returnJD(year + 1)
        }
        guard annualJD < nextAnnualJD else { throw TithiPraveshaError.invalidCycle }
        var monthJDs = [annualJD]
        var cursor = annualJD
        for _ in 0..<13 {
            // A lunar phase cannot recur in 25 days. Starting here avoids a
            // large search and excludes the already accepted boundary root.
            let candidate = try evaluator.firstPhaseReturn(target: natal.elongation, onOrAfter: cursor + 25)
            if candidate >= nextAnnualJD - Evaluator.boundaryTolerance { break }
            guard candidate > cursor else { throw TithiPraveshaError.invalidCycle }
            monthJDs.append(candidate)
            cursor = candidate
        }
        guard (12...13).contains(monthJDs.count) else { throw TithiPraveshaError.invalidCycle }
        func entry(_ jd: Double, number: Int) throws -> TithiReturn {
            let date = abs(jd - Ephemeris.julianDay(date: birthDate)) < Evaluator.boundaryTolerance
                ? birthDate : Ephemeris.date(julianDay: jd)
            let chart = try chartAt(date)
            let hour = try hora(chart)
            return TithiReturn(monthNumber: number, date: date, chart: chart,
                // At the exact return the phase is the natal target. Use that
                // target for discrete names at an exact 12-degree boundary;
                // finite-precision chart residuals can otherwise flip a tithi.
                phase: natal, horaLord: hour.lord, horaError: hour.error)
        }
        let months = try monthJDs.enumerated().map { try entry($0.element, number: $0.offset + 1) }
        // Half-open intervals: an exact new boundary belongs to its new month.
        let active = months.last(where: { $0.date <= referenceDate })?.monthNumber ?? 1
        return TithiPraveshaReport(natal: natal, natalHoraLord: natalHora.lord,
            natalHoraError: natalHora.error, annualYear: year, annual: months[0],
            nextAnnualDate: Ephemeris.date(julianDay: nextAnnualJD), months: months,
            activeMonthNumber: active, referenceDate: referenceDate)
    }

    private final class Evaluator {
        static let boundaryTolerance = 1e-8 // <1 ms; numerical boundary equality only.
        private let timeConvention: EphemerisTimeConvention
        private let nodeConvention: LunarNodeConvention
        private var cache: [Double: [String: PlanetPosition]] = [:]
        init(timeConvention: EphemerisTimeConvention, nodeConvention: LunarNodeConvention) {
            self.timeConvention = timeConvention; self.nodeConvention = nodeConvention
        }
        func positions(_ jd: Double) throws -> [String: PlanetPosition] {
            try Task.checkCancellation()
            if let existing = cache[jd] { return existing }
            let result = try Ephemeris.positions(julianDay: jd, nodeConvention: nodeConvention,
                                                timeConvention: timeConvention)
            cache[jd] = result
            return result
        }
        func phase(_ jd: Double) throws -> Double {
            let p = try positions(jd)
            return Astro.normalize(p["Mjesec"]!.longitude - p["Sunce"]!.longitude)
        }
        func solarIngress(target: Double, near: Double) throws -> Double {
            // The natal Sun is within 30 degrees of its sign's beginning.
            // This bracket is far narrower than a 180-degree discontinuity.
            var low = max(2378496.5, near - 35)
            var high = near + 1
            func difference(_ jd: Double) throws -> Double {
                Astro.signedDifference(try positions(jd)["Sunce"]!.longitude - target)
            }
            guard try difference(low) <= 0, try difference(high) >= 0 else {
                throw TithiPraveshaError.unbracketedReturn
            }
            for _ in 0..<64 {
                let middle = (low + high) / 2
                if middle == low || middle == high { break }
                if try difference(middle) < 0 { low = middle } else { high = middle }
            }
            // Return the inside-of-sign side of the bracket.
            return high
        }
        func firstPhaseReturn(target: Double, onOrAfter start: Double) throws -> Double {
            let initial = try phase(start)
            if abs(Astro.signedDifference(initial - target)) < 1e-7 { return start }
            let distance = Astro.normalize(target - initial)
            var unwrapped = initial
            let destination = initial + distance
            var previousAngle = initial
            var low = start
            for step in 1...36 {
                let high = start + Double(step)
                let angle = try phase(high)
                unwrapped += Astro.normalize(angle - previousAngle)
                if unwrapped >= destination {
                    var a = low, b = high
                    for _ in 0..<64 {
                        let middle = (a + b) / 2
                        if middle == a || middle == b { break }
                        let difference = Astro.signedDifference(try phase(middle) - target)
                        if difference < 0 { a = middle } else { b = middle }
                    }
                    return (a + b) / 2
                }
                previousAngle = angle
                low = high
            }
            throw TithiPraveshaError.unbracketedReturn
        }
    }
}
