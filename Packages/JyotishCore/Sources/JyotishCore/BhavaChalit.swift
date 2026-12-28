import Foundation

/// A bhāva in zodiacal order. All angles are sidereal longitudes (degrees).
public struct BhavaHouse: Equatable, Sendable, Identifiable {
    public let number: Int
    public var id: Int { number }
    public let start: Double
    public let middle: Double
    public let end: Double
}

/// Hāyanaratna 1.9, Saṃjñātantra 1.28. A separate chart for the
/// results of house occupation. Sign positions and relationships stay intact.
public struct BhavaChalit: Sendable, Equatable {
    public let houses: [BhavaHouse]
    private static let tolerance = 1e-9

    public init(chart: Chart, latitude: Double, longitude: Double) throws {
        let mids = try Ephemeris.sripatiCusps(julianDay: chart.julianDay,
                                             latitude: latitude, longitude: longitude)
        // Do not mix charts from different times/locations or silently swap
        // the horizon on polar dates where the ascendant convention differs.
        guard let first = mids.first,
              abs(Astro.signedDifference(first - chart.ascendantLongitude)) < 1e-6 else {
            throw EphemerisError.calculation("Središte prve bhāve ne odgovara Lagni ove karte.")
        }
        try self.init(midpoints: mids)
    }

    /// The bridge uses the trisected angular arcs ('O') as *centres*.
    /// The dividing lines ('S' in Swiss Ephemeris) lie halfway between them.
    public init(midpoints: [Double]) throws {
        let invalid = EphemerisError.calculation("Središta dvanaest bhāva ne čine ispravan krug.")
        guard midpoints.count == 12, midpoints.allSatisfy(\.isFinite) else { throw invalid }
        let mids = midpoints.map(Astro.normalize)
        let spans = mids.indices.map { Astro.normalize(mids[($0 + 1) % 12] - mids[$0]) }
        guard spans.allSatisfy({ $0 > 2 * Self.tolerance && $0 < 180 }),
              abs(spans.reduce(0, +) - 360) < Self.tolerance else { throw invalid }
        let ends = mids.indices.map { Astro.normalize(mids[$0] + spans[$0] / 2) }
        houses = mids.indices.map { index in
            BhavaHouse(number: index + 1, start: ends[(index + 11) % 12],
                       middle: mids[index], end: ends[index])
        }
    }

    /// At a junction the planet is on the line between two houses.
    public func junction(at longitude: Double) -> (before: Int, after: Int)? {
        guard longitude.isFinite else { return nil }
        let angle = Astro.normalize(longitude)
        guard let prior = houses.first(where: {
            abs(Astro.signedDifference(angle - $0.end)) <= Self.tolerance
        }) else { return nil }
        return (prior.number, prior.number % 12 + 1)
    }

    public func house(at longitude: Double) -> Int? {
        guard longitude.isFinite, junction(at: longitude) == nil else { return nil }
        let angle = Astro.normalize(longitude)
        return houses.first {
            Astro.normalize(angle - $0.start) < Astro.normalize($0.end - $0.start)
        }?.number
    }
}
