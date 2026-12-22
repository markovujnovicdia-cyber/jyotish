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
    public static let muddaLordOrder = ["Sunce", "Mjesec", "Mars", "Rahu", "Jupiter", "Saturn", "Merkur", "Ketu", "Venera"]

    private static func order(from lord: String) throws -> [String] {
        guard let index = lordOrder.firstIndex(of: lord) else {
            throw NatalCalculationError.unknownLord(lord)
        }
        return Array(lordOrder[index...]) + Array(lordOrder[..<index])
    }

    // Python timedelta rounds each duration to the nearest microsecond.
    private static func add(_ seconds: Double, to date: Date) -> Date {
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

    public static func muddaStartingLord(natalMoonLongitude: Double, completedYears: Int) throws -> String {
        let nakshatraNumber = try Nakshatra.at(longitude: natalMoonLongitude).index + 1
        // Reduce separately to avoid arithmetic overflow for arbitrary caller integers.
        let remainder = NatalMath.modulo(NatalMath.modulo(completedYears, 9) + nakshatraNumber - 2, 9)
        return muddaLordOrder[NatalMath.modulo(remainder - 1, 9)]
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

    /// Fraction of elapsed time between lunar crossings (BPHS 46.16 and Hāyanaratna 7.9).
    public static func lunarTimeFraction(chart: Chart) throws -> Double {
        guard let moon = chart.positions["Mjesec"] else { throw NatalCalculationError.missingPlanet("Mjesec") }
        let index = try Nakshatra.at(longitude: moon.longitude).index
        let entry = try lunarBoundary(target: Double(index * 360) / 27, from: chart.julianDay - 2, to: chart.julianDay)
        let exit = try lunarBoundary(target: Double((index + 1) * 360) / 27, from: chart.julianDay, to: chart.julianDay + 2)
        guard exit > entry else { throw NatalCalculationError.invalidPeriod }
        return (chart.julianDay - entry) / (exit - entry)
    }

    /// Hāyanaratna 7.9. The 360 parts span successive solar returns.
    public static func mudda(natalMoonLongitude: Double, completedYears: Int,
                             start: Date, end: Date, elapsedFraction: Double) throws -> [DashaPeriod] {
        guard start.timeIntervalSince1970.isFinite,
              end.timeIntervalSince1970.isFinite, end > start else {
            throw NatalCalculationError.invalidPeriod
        }
        let annualDays = end.timeIntervalSince(start) / 86400
        let scale = annualDays / 360
        let startingLord = try muddaStartingLord(natalMoonLongitude: natalMoonLongitude,
                                                 completedYears: completedYears)
        let elapsed = elapsedFraction
        guard (0..<1).contains(elapsed) else { throw NatalCalculationError.invalidPeriod }
        let remainingFraction = 1 - elapsed
        let rotated = try order(from: startingLord)
        var periods: [DashaPeriod] = []
        var cursor = start
        var totalDays = 0.0
        var index = 0
        while totalDays < 360 - 1e-6 {
            let lord = rotated[index % rotated.count]
            let fullDays = lordYears[lord]! * 3
            var duration = index == 0 ? fullDays * remainingFraction : fullDays
            if totalDays + duration > 360 { duration = 360 - totalDays }
            let next = add(duration * scale * 86400, to: cursor)
            periods.append(DashaPeriod(lord: lord, start: cursor, end: next))
            cursor = next
            totalDays += duration
            index += 1
        }
        if let last = periods.last {
            periods[periods.count - 1] = DashaPeriod(lord: last.lord, start: last.start, end: end)
        }
        return periods
    }

    /// Preserve the already-elapsed phase of the first major period instead of
    /// distributing nine new subperiods over its shortened visible balance.
    /// The final, truncated major period is likewise clipped without rescaling.
    public static func muddaSubperiods(parent: DashaPeriod, annualStart: Date,
                                       annualEnd: Date, elapsedFraction: Double) throws -> [DashaPeriod] {
        guard annualStart.timeIntervalSince1970.isFinite,
              annualEnd.timeIntervalSince1970.isFinite, annualEnd > annualStart, parent.end <= annualEnd,
              parent.start.timeIntervalSince1970.isFinite,
              parent.end.timeIntervalSince1970.isFinite,
              parent.start >= annualStart, parent.end > parent.start,
              let years = lordYears[parent.lord] else {
            throw NatalCalculationError.invalidPeriod
        }
        let phase = elapsedFraction
        guard (0..<1).contains(phase) else { throw NatalCalculationError.invalidPeriod }
        let days = annualEnd.timeIntervalSince(annualStart) / 86400
        let fullSeconds = years * 3 * days / 360 * 86400
        let fullStart = parent.start == annualStart ? add(-fullSeconds * phase, to: annualStart) : parent.start
        let fullEnd = add(fullSeconds, to: fullStart)
        let weights = Dictionary(uniqueKeysWithValues: zip(muddaLordOrder, [4,8,5,7,10,6,9,5,6]))
        var cursor = fullStart
        var result: [DashaPeriod] = []
        let sequence = try order(from: parent.lord)
        for lord in sequence {
            let next = lord == sequence.last ? fullEnd : cursor.addingTimeInterval(fullSeconds * Double(weights[lord]!) / 60)
            let start = max(parent.start, cursor)
            let end = min(parent.end, next, annualEnd)
            if end > start { result.append(DashaPeriod(lord: lord, start: start, end: end)) }
            cursor = next
        }
        return result
    }


}
