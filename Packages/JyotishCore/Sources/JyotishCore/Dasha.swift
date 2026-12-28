import Foundation

/// Civil conversion used for natal periods throughout the project.
public enum VimshottariYearConvention: String, Codable, Sendable {
    case julian
    public var daysPerYear: Double { Dasha.daysPerYear }
}

public struct DashaPeriod: Codable, Equatable, Sendable {
    public let lord: String
    public let start: Date
    public let end: Date

    public init(lord: String, start: Date, end: Date) {
        self.lord = lord
        self.start = start
        self.end = end
    }

    public func contains(_ date: Date) -> Bool { start <= date && date < end }
}

/// Retain the full first period, including its part before birth.
public enum Dasha {
    public static let daysPerYear = 365.25
    public static let lordOrder = ["Ketu", "Venera", "Sunce", "Mjesec", "Mars", "Rahu", "Jupiter", "Saturn", "Merkur"]
    public static let lordYears: [String: Double] = [
        "Ketu": 7, "Venera": 20, "Sunce": 6, "Mjesec": 10, "Mars": 7,
        "Rahu": 18, "Jupiter": 16, "Saturn": 19, "Merkur": 17
    ]

    static func order(from lord: String) throws -> [String] {
        guard let index = lordOrder.firstIndex(of: lord) else {
            throw NatalCalculationError.unknownLord(lord)
        }
        return Array(lordOrder[index...]) + Array(lordOrder[..<index])
    }

    // Python timedelta rounds each duration to the nearest microsecond.
    static func add(_ seconds: Double, to date: Date) -> Date {
        date.addingTimeInterval((seconds * 1_000_000).rounded(.toNearestOrEven) / 1_000_000)
    }

    public static func mahadashas(moonLongitude: Double, birthDate: Date, elapsedFraction: Double,
                                  yearsToCover: Double = 120,
                                  yearConvention: VimshottariYearConvention = .julian) throws -> [DashaPeriod] {
        guard birthDate.timeIntervalSince1970.isFinite, yearsToCover.isFinite,
              yearsToCover > 0, yearsToCover <= 10_000 else {
            throw NatalCalculationError.invalidPeriod
        }
        let nakshatra = try Nakshatra.at(longitude: moonLongitude)
        let rotated = try order(from: nakshatra.lord)
        guard (0..<1).contains(elapsedFraction) else { throw NatalCalculationError.invalidPeriod }
        let elapsedYears = lordYears[nakshatra.lord]! * elapsedFraction
        let yearDays = yearConvention.daysPerYear
        var cursor = add(-elapsedYears * yearDays * 86400, to: birthDate)
        let horizon = add(yearsToCover * yearDays * 86400, to: birthDate)
        var periods: [DashaPeriod] = []
        var index = 0
        while cursor < horizon {
            let lord = rotated[index % rotated.count]
            let end = add(lordYears[lord]! * yearDays * 86400, to: cursor)
            periods.append(DashaPeriod(lord: lord, start: cursor, end: end))
            cursor = end
            index += 1
        }
        return periods
    }

    public static func subperiods(parent: DashaPeriod) throws -> [DashaPeriod] {
        guard parent.start.timeIntervalSince1970.isFinite,
              parent.end.timeIntervalSince1970.isFinite, parent.end > parent.start else {
            throw NatalCalculationError.invalidPeriod
        }
        let rotated = try order(from: parent.lord)
        let duration = parent.end.timeIntervalSince(parent.start)
        var cursor = parent.start
        var periods: [DashaPeriod] = []
        for (index, lord) in rotated.enumerated() {
            let end = index == rotated.count - 1 ? parent.end
                : add(duration * (lordYears[lord]! / 120), to: cursor)
            periods.append(DashaPeriod(lord: lord, start: cursor, end: end))
            cursor = end
        }
        return periods
    }

    public static func current(in periods: [DashaPeriod], at date: Date) throws -> DashaPeriod {
        guard let period = periods.first(where: { $0.contains(date) }) else {
            throw NatalCalculationError.outsideDashaRange
        }
        return period
    }

    /// Ordered Maha, Antar, Pratyantar, Sookshma, Prana, with half-open boundaries.
    public static func currentFiveLevels(moonLongitude: Double, birthDate: Date, elapsedFraction: Double,
                                          at date: Date,
                                          yearConvention: VimshottariYearConvention = .julian) throws -> [DashaPeriod] {
        guard date.timeIntervalSince1970.isFinite else { throw NatalCalculationError.invalidDate }
        let years = max(120, date.timeIntervalSince(birthDate) / (86400 * yearConvention.daysPerYear) + 1)
        let sequence = try mahadashas(moonLongitude: moonLongitude, birthDate: birthDate, elapsedFraction: elapsedFraction,
                                     yearsToCover: years, yearConvention: yearConvention)
        var parent = try current(in: sequence, at: date)
        var result = [parent]
        for _ in 0..<4 {
            parent = try current(in: subperiods(parent: parent), at: date)
            result.append(parent)
        }
        return result
    }

    static func lunarBoundary(target: Double, from: Double, to: Double) throws -> Double {
        var lo = from, hi = to
        for _ in 0..<40 {
            try Task.checkCancellation()
            let mid = (lo + hi) / 2
            if mid == lo || mid == hi { break }
            guard let point = try Ephemeris.positions(julianDay: mid)["Mjesec"] else {
                throw NatalCalculationError.missingPlanet("Mjesec")
            }
            if Astro.signedDifference(point.longitude - target) < 0 { lo = mid } else { hi = mid }
        }
        return hi
    }

    /// Fraction of elapsed time between lunar crossings (BPHS 46.16).
    public static func lunarTimeFraction(chart: Chart) throws -> Double {
        guard let moon = chart.positions["Mjesec"] else { throw NatalCalculationError.missingPlanet("Mjesec") }
        let index = try Nakshatra.at(longitude: moon.longitude).index
        let entry = try lunarBoundary(target: Double(index * 360) / 27, from: chart.julianDay - 2, to: chart.julianDay)
        let exit = try lunarBoundary(target: Double((index + 1) * 360) / 27, from: chart.julianDay, to: chart.julianDay + 2)
        guard exit > entry else { throw NatalCalculationError.invalidPeriod }
        return (chart.julianDay - entry) / (exit - entry)
    }
}
