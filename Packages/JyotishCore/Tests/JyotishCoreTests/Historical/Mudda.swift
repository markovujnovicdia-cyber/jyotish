import Foundation
@testable import JyotishCore

/// Legacy timeline kept in the test target only, for the old Python fixtures.
extension Dasha {
    static let muddaLordOrder = ["Sunce", "Mjesec", "Mars", "Rahu", "Jupiter", "Saturn", "Merkur", "Ketu", "Venera"]

    static func muddaStartingLord(natalMoonLongitude: Double, completedYears: Int) throws -> String {
        let nakshatraNumber = try Nakshatra.at(longitude: natalMoonLongitude).index + 1
        // Reduce separately to avoid arithmetic overflow for arbitrary caller integers.
        let remainder = NatalMath.modulo(NatalMath.modulo(completedYears, 9) + nakshatraNumber - 2, 9)
        return muddaLordOrder[NatalMath.modulo(remainder - 1, 9)]
    }

    /// Hāyanaratna 7.9. The 360 parts span successive solar returns.
    static func mudda(natalMoonLongitude: Double, completedYears: Int,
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
    static func muddaSubperiods(parent: DashaPeriod, annualStart: Date,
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

    static func historicalMudda(natal: Chart, annual: AnnualResult) throws -> [DashaPeriod] {
        guard let moon = natal.positions["Mjesec"] else {
            throw NatalCalculationError.missingPlanet("Mjesec")
        }
        return try mudda(natalMoonLongitude: moon.longitude, completedYears: annual.completedYears,
                         start: annual.returnDate, end: annual.nextReturnDate,
                         elapsedFraction: lunarTimeFraction(chart: natal))
    }
}
