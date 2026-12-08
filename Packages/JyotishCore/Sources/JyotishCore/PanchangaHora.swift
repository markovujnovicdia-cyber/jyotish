import Foundation

public struct PanchangaHoraResult: Sendable, Equatable {
    public let lord: String
    /// One-based, equal sixty-minute hours from the preceding sunrise.
    public let number: Int
    public let sunrise: Date
    public let start: Date
    public let end: Date
}

/// Panchanga hora in the existing PL9 compatibility profile. The sunrise
/// search follows the independent Ganaka reconstruction at commit
/// 08589fa0c0b2b75bb4c99303016f1c651f610035, panchanga/sunrise.ts;
/// weekday and hour numbering follow compute.ts and astronomy.ts. This is
/// separate from Shadbala and never changes its sunrise or bala calculations.
public enum PanchangaHora {
    private static let order = ["Sunce", "Venera", "Merkur", "Mjesec", "Saturn", "Jupiter", "Mars"]
    private static let weekdays = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
    private static let meanSunSpeed = 0.985653

    public static func calculate(chart: Chart, latitude: Double, longitude: Double,
                                 timeZone: TimeZone,
                                 timeConvention: EphemerisTimeConvention = .parasharaLight2000) throws -> PanchangaHoraResult {
        guard chart.julianDay.isFinite, latitude.isFinite, longitude.isFinite,
              abs(latitude) < 90, abs(longitude) <= 180,
              chart.ascendantLongitude.isFinite, (0..<360).contains(chart.ascendantLongitude),
              let sun = chart.positions["Sunce"], sun.name == "Sunce",
              sun.longitude.isFinite, (0..<360).contains(sun.longitude), sun.speed.isFinite else {
            throw EphemerisError.invalidCoordinates
        }
        guard (2_378_496.5..<2_597_641.5).contains(chart.julianDay) else {
            throw EphemerisError.unsupportedDate
        }
        // The compatibility secants are known to become unreliable near the
        // polar limit. Do not invent a preceding sunrise in that region.
        guard abs(latitude) <= 65 else { throw EphemerisError.unavailableHorizon }
        let jd = chart.julianDay
        func lagna(_ at: Double) throws -> Double {
            try Ephemeris.ascendant(julianDay: at, latitude: latitude, longitude: longitude,
                                   timeConvention: timeConvention)
        }
        func sunAt(_ at: Double) throws -> Double {
            try Ephemeris.sunLongitude(julianDay: at, timeConvention: timeConvention)
        }
        let sun0 = try sunAt(jd)
        let lagna0 = try lagna(jd)
        let guess = jd + Astro.normalize(sun0 - lagna0) / 360 - 1
        var t = guess, slope = 360.0, previousT = guess, previousAngle = 0.0
        for iteration in 1...9 {
            try Task.checkCancellation()
            let here = try lagna(t)
            let target = sun0 + (t - jd) * meanSunSpeed
            let gap = Astro.signedDifference(target - here)
            if abs(gap) < 0.0005 { break }
            if iteration > 1 {
                guard t != previousT else { throw EphemerisError.unavailableHorizon }
                slope = Astro.signedDifference(here - previousAngle) / (t - previousT)
            }
            if abs(latitude) > 60 && iteration < 4 { slope *= 2 }
            guard slope.isFinite, abs(slope) > 1e-12 else { throw EphemerisError.unavailableHorizon }
            previousT = t
            previousAngle = here
            t += gap / slope
            guard t.isFinite else { throw EphemerisError.unavailableHorizon }
        }
        // The source takes one final secant step against the true Sun.
        t += try Astro.signedDifference(sunAt(t) - lagna(t)) / slope
        guard t.isFinite, t <= jd else { throw EphemerisError.unavailableHorizon }
        let residual = try abs(Astro.signedDifference(lagna(t) - sunAt(t)))
        guard residual < 0.05 else { throw EphemerisError.unavailableHorizon }
        let date = Ephemeris.date(julianDay: jd)
        let sunrise = Ephemeris.date(julianDay: t)
        let weekday = try vedicWeekday(chart: chart, timeZone: timeZone)
        return try hour(at: date, sunrise: sunrise, weekday: weekday)
    }

    /// Gregorian clock weekday, with the preceding day used during the
    /// pre-noon night according to the chart's Lagna–Sun horizon test.
    /// Sunday is zero. The IANA offset is evaluated at this exact instant.
    static func vedicWeekday(chart: Chart, timeZone: TimeZone) throws -> Int {
        guard chart.julianDay.isFinite, chart.ascendantLongitude.isFinite,
              (0..<360).contains(chart.ascendantLongitude),
              let sun = chart.positions["Sunce"], sun.longitude.isFinite,
              (0..<360).contains(sun.longitude) else { throw EphemerisError.invalidCoordinates }
        let date = Ephemeris.date(julianDay: chart.julianDay)
        let local = chart.julianDay + Double(timeZone.secondsFromGMT(for: date)) / 86400
        let night = Astro.normalize(chart.ascendantLongitude - sun.longitude) >= 180
        let beforeNoon = local - floor(local) >= 0.5
        let days = floor(local - 2_380_557.5) - (night && beforeNoon ? 1 : 0)
        guard days.isFinite, abs(days) < Double(Int.max / 2) else { throw EphemerisError.invalidCoordinates }
        return modulo(Int(days) + 6, 7)
    }

    /// Equal-hour sequence helper; an exact new boundary belongs to its next
    /// hour. Date arithmetic preserves exact 3600-second synthetic boundaries.
    static func hour(at date: Date, sunrise: Date, weekday: Int) throws -> PanchangaHoraResult {
        let elapsed = date.timeIntervalSince(sunrise)
        guard date.timeIntervalSince1970.isFinite, sunrise.timeIntervalSince1970.isFinite,
              (0..<7).contains(weekday), elapsed.isFinite, elapsed >= 0, elapsed < 26 * 3600 else {
            throw EphemerisError.unavailableHorizon
        }
        let index = Int(floor(elapsed / 3600))
        let first = order.firstIndex(of: weekdays[weekday])!
        let start = sunrise.addingTimeInterval(Double(index) * 3600)
        return PanchangaHoraResult(lord: order[(first + index) % 7], number: index + 1,
                                   sunrise: sunrise, start: start, end: start.addingTimeInterval(3600))
    }

    private static func modulo(_ value: Int, _ divisor: Int) -> Int { (value % divisor + divisor) % divisor }
}
