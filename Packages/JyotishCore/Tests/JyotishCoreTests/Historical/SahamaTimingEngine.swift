import Foundation
@testable import JyotishCore

public enum SahamaTimingError: Error, LocalizedError, Equatable {
    case invalidInput
    case circumpolarAscension
    case solarCrossingNotFound
    public var errorDescription: String? {
        switch self {
        case .invalidInput: return "Nevaljani podaci vremenskog izračuna sahame."
        case .circumpolarAscension: return "Kosa ascenzija nije određena na ovoj geografskoj širini."
        case .solarCrossingNotFound: return "Traženi Sunčev prijelaz nije pronađen."
        }
    }
}

public enum SahamaTimingMethod: String, Codable, Sendable {
    case kisimaCivilDays, kisimaSolarDays, yadavaSignIngress, muddaLordPeriod
    case mixedAscensionUnverified
    public var label: String {
        switch self {
        case .kisimaCivilDays: return "Kisima · građanski dani"
        case .kisimaSolarDays: return "Kisima · solarni dani"
        case .yadavaSignIngress: return "Yadava · ulazak u znak"
        case .muddaLordPeriod: return "Mudda · razdoblje vladara"
        case .mixedAscensionUnverified: return "Miješane ascenzije"
        }
    }
}

public struct SahamaTimingResult: Codable, Sendable, Identifiable {
    public let id: String
    public let method: SahamaTimingMethod
    public let date: Date?
    public let endDate: Date?
    public let directedArc: Double?
    public let obliqueArc: Double?
    public let targetSign: Int?
    public let verification: SahamaVerification
    public let source: SahamaSourceReference
    /// An implementation/unit qualification, never an event prediction.
    public let qualification: String?
}

public struct SahamaAscensionGeometry: Codable, Sendable {
    public let latitude: Double
    public let tropicalOffset: Double
    public let obliquity: Double
    public init(latitude: Double, tropicalOffset: Double, obliquity: Double) {
        self.latitude = latitude; self.tropicalOffset = tropicalOffset; self.obliquity = obliquity
    }
}

/// A timing window has no favorable/adverse meaning on its own. Only a
/// specifically sourced manifestation rule may attach that meaning to it.
public struct SahamaAnnualHalf: Codable, Sendable, Identifiable {
    public let number: Int
    public let start: Date
    public let end: Date
    public var id: Int { number }
}

/// Hāyanaratna 4.7 / Tājikamuktāvali 35 / Romaka. The source's ascension
/// procedure is a sign-wise approximation, not a physical transit prediction.
public enum SahamaTimingEngine {
    public static let kisimaSource = SahamaSourceReference(
        id: "hayanaratna-4.7-kisima", author: "Tājikamuktāvali / Romaka, cit. Balabhadra",
        chapter: "4.7", passage: "Tājikamuktāvali 35; bilješke 90–91", pages: "418–419",
        note: "Kose ascenzije u palama; 10 pala odgovara jednom stupnju ascenzije.")
    public static let yadavaSource = SahamaSourceReference(
        id: "hayanaratna-4.7-yadava", author: "Yādava, cit. Balabhadra",
        chapter: "4.7", passage: "Tājikayogasudhānidhi 11.34", pages: "418–419")

    /// Mean obliquity, IAU 1980 polynomial. This is the explicitly selected
    /// astronomical geometry for modern rising times, not an ancient table.
    public static func meanObliquity(julianDay: Double) throws -> Double {
        guard julianDay.isFinite else { throw SahamaTimingError.invalidInput }
        let t = (julianDay - 2451545) / 36525
        return 23.4392911111 + (-46.815 * t - 0.00059 * t * t + 0.001813 * t * t * t) / 3600
    }

    /// Right ascension of a point on the tropical ecliptic, in degrees.
    public static func rightAscension(tropicalLongitude: Double, obliquity: Double) throws -> Double {
        guard tropicalLongitude.isFinite, obliquity.isFinite,
              (0..<90).contains(obliquity) else { throw SahamaTimingError.invalidInput }
        let lambda = tropicalLongitude * .pi / 180
        let epsilon = obliquity * .pi / 180
        return Astro.normalize(atan2(sin(lambda) * cos(epsilon), cos(lambda)) * 180 / .pi)
    }

    /// Rising/oblique ascension = RA − ascensional difference. A point which
    /// does not rise has no real value; it is not replaced by zero.
    public static func obliqueAscension(tropicalLongitude: Double, latitude: Double,
                                        obliquity: Double) throws -> Double {
        guard latitude.isFinite, abs(latitude) < 90 else { throw SahamaTimingError.invalidInput }
        let ra = try rightAscension(tropicalLongitude: tropicalLongitude, obliquity: obliquity)
        let declination = asin(sin(tropicalLongitude * .pi / 180) * sin(obliquity * .pi / 180))
        let argument = tan(latitude * .pi / 180) * tan(declination)
        guard argument >= -1, argument <= 1 else { throw SahamaTimingError.circumpolarAscension }
        return Astro.normalize(ra - asin(argument) * 180 / .pi)
    }

    /// Integrate fractions of the actual signs traversed from ruler to saham,
    /// multiplying each fraction by that sign's rising time. The tropical
    /// offset translates the chart's sidereal longitude; it never changes the
    /// chart's ayanamsha. Each 30° sign is interpolated linearly as in note 90.
    public static func kisimaObliqueArc(sahamaLongitude: Double, lordLongitude: Double,
                                       latitude: Double, tropicalOffset: Double,
                                       obliquity: Double) throws -> Double {
        guard [sahamaLongitude, lordLongitude, latitude, tropicalOffset, obliquity].allSatisfy(\.isFinite),
              abs(latitude) < 90, (0..<90).contains(obliquity) else { throw SahamaTimingError.invalidInput }
        // A whole-sign table needs every sign to rise. At higher latitudes a
        // table can be undefined even if one of the endpoints itself rises.
        guard abs(latitude) < 90 - obliquity else { throw SahamaTimingError.circumpolarAscension }
        let distance = Astro.normalize(sahamaLongitude - lordLongitude)
        var cursor = Astro.normalize(lordLongitude)
        var remaining = distance
        var sum = 0.0
        for _ in 0..<13 where remaining > 1e-12 {
            let signStart = floor(cursor / 30) * 30
            let segment = min(remaining, signStart + 30 - cursor)
            let startOA = try obliqueAscension(tropicalLongitude: signStart + tropicalOffset,
                                               latitude: latitude, obliquity: obliquity)
            let endOA = try obliqueAscension(tropicalLongitude: signStart + 30 + tropicalOffset,
                                             latitude: latitude, obliquity: obliquity)
            let signAscensionsDegrees = Astro.normalize(endOA - startOA)
            // Rising degrees ×10 = palas. Fraction of sign × palas /10 =
            // the source's kisima days; no 24-second civil-time substitution.
            sum += segment / 30 * signAscensionsDegrees
            cursor += segment
            remaining -= segment
        }
        guard remaining <= 1e-8, sum.isFinite else { throw SahamaTimingError.invalidInput }
        return sum
    }

    public static func annualHalves(start: Date, end: Date) throws -> [SahamaAnnualHalf] {
        guard start.timeIntervalSince1970.isFinite, end.timeIntervalSince1970.isFinite,
              end > start else { throw SahamaTimingError.invalidInput }
        let middle = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
        return [SahamaAnnualHalf(number: 1, start: start, end: middle),
                SahamaAnnualHalf(number: 2, start: middle, end: end)]
    }

    public static func yadavaTargetSign(sahamaLongitude: Double, lordLongitude: Double,
                                       sunLongitude: Double) throws -> Int {
        guard [sahamaLongitude, lordLongitude, sunLongitude].allSatisfy(\.isFinite) else {
            throw SahamaTimingError.invalidInput
        }
        let directed = Astro.normalize(sahamaLongitude - lordLongitude)
        return Int(Astro.normalize(sunLongitude + directed) / 30)
    }

    /// Pure solar root search is shared by the solar-day and sign-ingress
    /// variants. The injected longitude permits independent numerical tests.
    public static func solarAdvanceDate(start: Date, degrees: Double, maximumDays: Double = 370,
                                        longitudeAt: (Date) throws -> Double) throws -> Date {
        guard start.timeIntervalSince1970.isFinite, degrees.isFinite, degrees >= 0,
              degrees < 360, maximumDays.isFinite, maximumDays > 0,
              maximumDays <= 400 else { throw SahamaTimingError.invalidInput }
        if degrees <= 1e-12 { return start }
        var previousDate = start
        var previousLongitude = try longitudeAt(start)
        guard previousLongitude.isFinite else { throw SahamaTimingError.invalidInput }
        var accumulated = 0.0
        let steps = Int(ceil(maximumDays))
        for index in 1...steps {
            if index % 32 == 0 { try Task.checkCancellation() }
            let day = min(Double(index), maximumDays)
            let date = start.addingTimeInterval(day * 86400)
            let longitude = try longitudeAt(date)
            guard longitude.isFinite else { throw SahamaTimingError.invalidInput }
            let advance = Astro.signedDifference(longitude - previousLongitude)
            guard advance > 0, advance < 5 else { throw SahamaTimingError.solarCrossingNotFound }
            if accumulated + advance >= degrees {
                var low = previousDate, high = date
                let baseLongitude = previousLongitude
                let goal = degrees - accumulated
                for _ in 0..<50 {
                    let middle = low.addingTimeInterval(high.timeIntervalSince(low) / 2)
                    let difference = Astro.signedDifference(try longitudeAt(middle) - baseLongitude) - goal
                    if abs(difference) < 1e-9 || high.timeIntervalSince(low) < 0.01 { return middle }
                    if difference < 0 { low = middle } else { high = middle }
                }
                return low.addingTimeInterval(high.timeIntervalSince(low) / 2)
            }
            accumulated += advance
            previousDate = date; previousLongitude = longitude
        }
        throw SahamaTimingError.solarCrossingNotFound
    }

    /// One runtime Kisima uses Gansten's solar-day clarification. The civil-day
    /// approximation is retained as a separate research utility, not a user
    /// selectable calculation mode. Dates are not assertions of events.
    public static func calculate(sahamaID: String, longitude: Double, lordLongitude: Double,
                                  annual: AnnualResult, latitude: Double) throws -> [SahamaTimingResult] {
        let context = SahamaChartContext(chart: annual.chart, isDay: annual.isDay, latitude: latitude)
        return try calculate(sahamaID: sahamaID, longitude: longitude, lordLongitude: lordLongitude,
                             context: context, timeConvention: annual.timeConvention)
    }

    public static func geometry(context: SahamaChartContext,
                                timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> SahamaAscensionGeometry {
        guard let sun = context.chart.positions["Sunce"], sun.longitude.isFinite else {
            throw SahamaTimingError.invalidInput
        }
        let tropical = try Ephemeris.tropicalPositions(julianDay: context.chart.julianDay,
                                                       timeConvention: timeConvention)["Sunce"]!
        return SahamaAscensionGeometry(latitude: context.latitude,
            tropicalOffset: Astro.normalize(tropical.longitude - sun.longitude),
            obliquity: try meanObliquity(julianDay: context.chart.julianDay))
    }

    /// Light-weight table estimate. Build geometry once per chart, then reuse
    /// it for all rows; no per-row ephemeris search is performed here.
    public static func civilKisima(sahamaID: String, longitude: Double, lordLongitude: Double,
                                  start: Date, geometry: SahamaAscensionGeometry) throws -> SahamaTimingResult {
        guard start.timeIntervalSince1970.isFinite else { throw SahamaTimingError.invalidInput }
        let arc = try kisimaObliqueArc(sahamaLongitude: longitude, lordLongitude: lordLongitude,
            latitude: geometry.latitude, tropicalOffset: geometry.tropicalOffset, obliquity: geometry.obliquity)
        return SahamaTimingResult(id: sahamaID + "/kisima-civil", method: .kisimaCivilDays,
            date: start.addingTimeInterval(arc * 86400), endDate: nil,
            directedArc: Astro.normalize(longitude - lordLongitude), obliqueArc: arc, targetSign: nil,
            verification: .documentedVariant, source: kisimaSource,
            qualification: "Približna pretvorba stupnja ascenzije u građanski dan; bilješka 90.")
    }

    public static func calculate(sahamaID: String, longitude: Double, lordLongitude: Double,
                                  context: SahamaChartContext,
                                  timeConvention: EphemerisTimeConvention = .currentSwiss,
                                  geometry cachedGeometry: SahamaAscensionGeometry? = nil,
                                  solarLongitudeAt sampler: ((Date) throws -> Double)? = nil) throws -> [SahamaTimingResult] {
        guard longitude.isFinite, lordLongitude.isFinite, context.latitude.isFinite,
              let sun = context.chart.positions["Sunce"] else { throw SahamaTimingError.invalidInput }
        let directed = Astro.normalize(longitude - lordLongitude)
        // A report may share one geometry and daily Sun cache among hundreds
        // of lots. The caller must build both for this same chart/convention.
        let ascensionGeometry: SahamaAscensionGeometry
        if let cachedGeometry {
            guard cachedGeometry.latitude == context.latitude else { throw SahamaTimingError.invalidInput }
            ascensionGeometry = cachedGeometry
        } else {
            ascensionGeometry = try geometry(context: context, timeConvention: timeConvention)
        }
        let offset = ascensionGeometry.tropicalOffset
        let obliquity = ascensionGeometry.obliquity
        func solar(_ date: Date) throws -> Double {
            if let sampler { return try sampler(date) }
            return try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: date),
                                               timeConvention: timeConvention)
        }
        var results: [SahamaTimingResult] = []
        do {
            let arc = try kisimaObliqueArc(sahamaLongitude: longitude, lordLongitude: lordLongitude,
                                            latitude: context.latitude, tropicalOffset: offset, obliquity: obliquity)
            let solarDate = try solarAdvanceDate(start: context.date, degrees: arc, longitudeAt: solar)
            results.append(SahamaTimingResult(id: sahamaID + "/kisima-solar", method: .kisimaSolarDays,
                date: solarDate, endDate: nil, directedArc: directed, obliqueArc: arc, targetSign: nil,
                verification: .documentedVariant, source: kisimaSource,
                qualification: "Solarni dan je Sunčev pomak 1°; suvremene kose ascenzije, linearne po znaku."))
        } catch SahamaTimingError.circumpolarAscension {
            results.append(SahamaTimingResult(id: sahamaID + "/kisima-unavailable", method: .kisimaSolarDays,
                date: nil, endDate: nil, directedArc: directed, obliqueArc: nil, targetSign: nil,
                verification: .unverified, source: kisimaSource, qualification: SahamaTimingError.circumpolarAscension.errorDescription))
        }
        let sign = try yadavaTargetSign(sahamaLongitude: longitude, lordLongitude: lordLongitude,
                                        sunLongitude: sun.longitude)
        let ingressArc = Astro.normalize(Double(sign * 30) - sun.longitude)
        let ingressDate = try solarAdvanceDate(start: context.date, degrees: ingressArc, longitudeAt: solar)
        results.append(SahamaTimingResult(id: sahamaID + "/yadava", method: .yadavaSignIngress,
            date: ingressDate, endDate: nil, directedArc: directed, obliqueArc: nil, targetSign: sign,
            verification: .verified, source: yadavaSource, qualification: nil))
        return results
    }

    /// The text says 'respective periods'; using the application's Mudda
    /// timeline is a separately labelled additional period selection.
    public static func muddaPeriods(sahamaID: String, lord: String,
                                    periods: [DashaPeriod]) -> [SahamaTimingResult] {
        periods.enumerated().filter { $0.element.lord == lord }.map { index, period in
            SahamaTimingResult(id: sahamaID + "/mudda/\(index)", method: .muddaLordPeriod,
                date: period.start, endDate: period.end, directedArc: nil, obliqueArc: nil,
                targetSign: nil, verification: .documentedVariant, source: kisimaSource,
                qualification: "Povezivanje s postojećom Mudda vremenskom crtom aplikacije.")
        }
    }
}
