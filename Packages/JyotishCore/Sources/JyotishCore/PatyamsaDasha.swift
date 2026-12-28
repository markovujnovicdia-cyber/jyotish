import Foundation

/// Hāyanaratna 7.1, 7.8 and 8.7. The same calculation spans one annual
/// or one monthly return interval. Neither the natal Moon nor nodes enter it.
public struct PatyamsaDasha: Sendable {
    public let periods: [DashaPeriod]

    private struct Share: Sendable {
        let lord: String
        let weight: Double
    }
    private let shares: [Share]

    public init(chart: Chart, start: Date, end: Date) throws {
        let shares = try Self.deductedDegrees(chart: chart)
        self.shares = shares
        periods = try Self.partition(shares, start: start, end: end)
    }

    /// Keep the chart's original differences. Rotate their order only.
    public func subperiods(of parent: DashaPeriod) throws -> [DashaPeriod] {
        guard periods.contains(parent),
              let index = shares.firstIndex(where: { $0.lord == parent.lord }) else {
            throw NatalCalculationError.invalidPeriod
        }
        let rotated = Array(shares[index...]) + shares[..<index]
        return try Self.partition(rotated, start: parent.start, end: parent.end)
    }

    private static func deductedDegrees(chart: Chart) throws -> [Share] {
        guard (0.0..<360.0).contains(chart.ascendantLongitude) else {
            throw TajikaError.invalidCoordinate
        }
        let names = ["Lagna"] + PlanetaryStrength.planets
        var entries = [(lord: String, degree: Double)]()
        for name in names {
            if name == "Lagna" {
                entries.append((name, chart.ascendantLongitude.truncatingRemainder(dividingBy: 30)))
            } else {
                guard let p = chart.positions[name] else { throw TajikaError.missingPlanet(name) }
                guard p.name == name else { throw TajikaError.invalidPlanet(p.name) }
                guard (0.0..<360.0).contains(p.longitude), p.speed.isFinite else {
                    throw TajikaError.invalidCoordinate
                }
                entries.append((name, p.degree))
            }
        }

        // Do not round to the displayed arcsecond. When degrees coincide,
        // each member gets the gap from the previous strictly smaller value.
        let groups = Dictionary(grouping: entries, by: { $0.degree })
        var previous = 0.0
        var result: [Share] = []
        for degree in groups.keys.sorted() {
            let weight = degree - previous
            previous = degree
            guard weight > 0, let group = groups[degree] else { continue }
            let lords = group.map(\.lord)
            let ordered = lords.count == 1 ? lords : try tieOrder(lords, chart: chart)
            result += ordered.map { Share(lord: $0, weight: weight) }
        }
        return result
    }

    // Only an exact tie enters here. Use the existing fivefold strength;
    // the ascendant is represented by its ruler (see docs/PATYAMSA.md).
    private static func tieOrder(_ lords: [String], chart: Chart) throws -> [String] {
        let ranked = try lords.enumerated().map { index, lord in
            let planet = lord == "Lagna" ? Astro.signLords[chart.ascendantSign] : lord
            guard let body = chart.positions[planet] else { throw TajikaError.missingPlanet(planet) }
            let strength = try PlanetaryStrength.panchavargiya(planet: planet, positions: chart.positions).total
            return (lord: lord, strength: strength, speed: abs(body.speed), index: index)
        }
        return ranked.sorted { a, b in
            if a.strength != b.strength { return a.strength > b.strength }
            if a.speed != b.speed { return a.speed < b.speed }
            return a.index < b.index
        }.map(\.lord)
    }

    private static func partition(_ shares: [Share], start: Date, end: Date) throws -> [DashaPeriod] {
        let duration = end.timeIntervalSince(start)
        let total = shares.reduce(0.0) { $0 + $1.weight }
        guard duration.isFinite, duration > 0, total > 0 else {
            throw NatalCalculationError.invalidPeriod
        }
        var result: [DashaPeriod] = []
        var cumulative = 0.0
        var cursor = start
        for (index, share) in shares.enumerated() {
            cumulative += share.weight
            // Derive boundaries from a common origin, pin the final instant
            // and omit spans below Date's resolution rather than adding time.
            let boundary = index == shares.count - 1 ? end
                : min(end, start.addingTimeInterval(duration * (cumulative / total)))
            guard boundary > cursor else { continue }
            result.append(DashaPeriod(lord: share.lord, start: cursor, end: boundary))
            cursor = boundary
        }
        return result
    }
}
