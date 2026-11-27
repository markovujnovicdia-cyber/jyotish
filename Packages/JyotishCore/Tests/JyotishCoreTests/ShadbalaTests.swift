import Foundation
import XCTest
@testable import JyotishCore

final class ShadbalaTests: XCTestCase {
    private struct Fixture: Decodable {
        let planetOrder: [String]
        let rows: [String: [Double]]
    }

    private func fixture() throws -> Fixture {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9Shadbala", withExtension: "json"))
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    private func chart() throws -> Chart {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.0 + 22.0 / 60,
                                    nodeConvention: .meanTropicalTrueAyanamsa,
                                    timeConvention: .historical2019Forecast)
    }

    func testAllFiveSthanaComponentsAndTotalsAgainstIndependentPL9Sheet() throws {
        let reference = try fixture()
        let actual = try Shadbala.sthana(chart: chart())
        XCTAssertEqual(actual.count, 7)
        for (index, name) in reference.planetOrder.enumerated() {
            let value = try XCTUnwrap(actual[name])
            let pairs = [("uchcha", value.uchcha), ("saptavargaja", value.saptaVargaja),
                         ("ojhayugma", value.ojhayugma), ("kendradi", value.kendradi),
                         ("drekkana", value.drekkana), ("sthana", value.total)]
            for (component, result) in pairs {
                XCTAssertEqual(result, try XCTUnwrap(reference.rows[component])[index],
                               accuracy: 0.0051, "\(name)/\(component)")
            }
        }
    }

    func testDigUsesActualCardinalsAndMatchesAllSevenExternalValues() throws {
        let reference = try fixture()
        let chart = try chart()
        let cusps = try Ephemeris.sripatiCusps(julianDay: chart.julianDay, latitude: 45.45,
                                               longitude: 16.0 + 22.0 / 60,
                                               timeConvention: .historical2019Forecast)
        let actual = try Shadbala.dig(chart: chart, houseCusps: cusps)
        for (index, name) in reference.planetOrder.enumerated() {
            XCTAssertEqual(try XCTUnwrap(actual[name]), try XCTUnwrap(reference.rows["dig"])[index],
                           accuracy: 0.0051, name)
        }
        let equalCusps = (0..<12).map { Astro.normalize(chart.ascendantLongitude + Double($0) * 30) }
        let wrongHouseSystem = try Shadbala.dig(chart: chart, houseCusps: equalCusps)
        XCTAssertGreaterThan(abs(try XCTUnwrap(actual["Sunce"]) - XCTUnwrap(wrongHouseSystem["Sunce"])), 1)
    }

    func testNaisargikaUsesTheConfirmedRoundedPercentageConvention() throws {
        let reference = try fixture()
        for (index, name) in reference.planetOrder.enumerated() {
            XCTAssertEqual(try XCTUnwrap(Shadbala.naisargika[name]),
                           try XCTUnwrap(reference.rows["naisargika"])[index], accuracy: 1e-12)
        }
        XCTAssertEqual(try XCTUnwrap(Shadbala.naisargika["Mars"]), 17.16, accuracy: 1e-12)
        XCTAssertNotEqual(try XCTUnwrap(Shadbala.naisargika["Mars"]), 120.0 / 7)
    }

    func testDrigMatchesSignedExternalValuesWithConfirmedMercuryAndWeightSettings() throws {
        let reference = try fixture()
        let chart = try chart()
        XCTAssertTrue(try ShadbalaTimeStrength.isMercuryMalefic(positions: chart.positions))
        let actual = try Shadbala.drig(positions: chart.positions)
        for (index, name) in reference.planetOrder.enumerated() {
            XCTAssertEqual(try XCTUnwrap(actual[name]), try XCTUnwrap(reference.rows["drig"])[index],
                           accuracy: 0.0051, name)
        }
        XCTAssertLessThan(try XCTUnwrap(actual["Mjesec"]), 0)
        XCTAssertLessThan(try XCTUnwrap(actual["Jupiter"]), 0)
        XCTAssertLessThan(try XCTUnwrap(actual["Saturn"]), 0)
    }

    func testHoraAndParashariDrekkanaAtSegmentBoundaries() {
        for (longitude, sign) in [(0.0, 4), (14.999999, 4), (15.0, 5), (15.000001, 3), (29.999999, 3),
                                  (30.0, 3), (44.999999, 3), (45.0, 4), (59.999999, 4)] {
            XCTAssertEqual(Shadbala.vargaSign(longitude: longitude, division: 2), sign)
        }
        // Documented PL9 endpoint defect, not a conventional Hora rule:
        // exactly 15 degrees of every odd sign maps to Virgo.
        for sign in stride(from: 0, to: 12, by: 2) {
            let endpoint = Double(sign) * 30 + 15
            XCTAssertEqual(Shadbala.vargaSign(longitude: endpoint - 0.000001, division: 2), 4)
            XCTAssertEqual(Shadbala.vargaSign(longitude: endpoint, division: 2), 5)
            XCTAssertEqual(Shadbala.vargaSign(longitude: endpoint + 0.000001, division: 2), 3)
        }
        for (longitude, sign) in [(0.0, 0), (9.999999, 0), (10.0, 4), (20.0, 8),
                                  (30.0, 1), (40.0, 5), (50.0, 9)] {
            XCTAssertEqual(Shadbala.vargaSign(longitude: longitude, division: 3), sign)
        }
    }

    func testPL9CompatibilityTrimsamsaEndpointsCloseThePrecedingSegment() {
        for (longitude, sign) in [(0.0, 0), (4.999999, 0), (5.0, 0), (5.000001, 10),
                                  (10.0, 10), (10.000001, 8), (18.0, 8), (18.000001, 2),
                                  (25.0, 2), (25.000001, 6), (29.999999, 6), (30.0, 1),
                                  (35.0, 1), (35.000001, 5), (42.0, 5), (42.000001, 11),
                                  (50.0, 11), (50.000001, 9), (55.0, 9), (55.000001, 7),
                                  (59.999999, 7)] {
            XCTAssertEqual(Shadbala.vargaSign(longitude: longitude, division: 30), sign)
        }
    }

    func testDirectedAspectMaximaSpecialIntervalsAndBounds() {
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Sunce", angle: 60), 15)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Sunce", angle: 300), 0)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Sunce", angle: 180), 60)
        for (planet, angles) in [("Mars", [90.0, 210]), ("Jupiter", [120.0, 240]), ("Saturn", [60.0, 270])] {
            for angle in angles {
                XCTAssertEqual(Shadbala.directedAspectStrength(planet: planet, angle: angle), 60)
            }
        }
        // Published PL9 graded-aspect convention: Jupiter's special peaks
        // decline by one per degree for thirty degrees, endpoints included.
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 135), 45)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 150), 30)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 150.000001), 0.000002, accuracy: 1e-10)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 270), 30)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 270.000001), 14.9999995, accuracy: 1e-10)
        for name in Shadbala.planets {
            for step in 0..<1440 {
                let value = Shadbala.directedAspectStrength(planet: name, angle: Double(step) / 4)
                XCTAssertTrue((0...60).contains(value), "\(name) at \(Double(step) / 4)")
            }
        }
    }

    func testMoolatrikonaAndOwnContributionsAreNotDoubleCounted() throws {
        // All planets are just inside Leo. Sun's D1 is Moolatrikona (45), D2/D3/D7/D12
        // are own (4×30), and its Aries D9/D30 are neutral after combining
        // natural friendship with temporary enmity (2×7.5): 180 virupas.
        let positions = Dictionary(uniqueKeysWithValues: Shadbala.planets.map {
            ($0, PlanetPosition(name: $0, longitude: 120.000001, speed: 1))
        })
        let chart = Chart(julianDay: 2451545, ascendantLongitude: 0, positions: positions)
        let value = try XCTUnwrap(Shadbala.sthana(chart: chart)["Sunce"])
        XCTAssertEqual(value.saptaVargaja, 180)
    }

    func testPL9CompatibilityMoolatrikonaUsesStrictOpenLimits() {
        // This is specifically PL9 Saptavargaja, not general dignity/status.
        let intervals: [(String, Double, Double)] = [
            ("Sunce", 120, 140), ("Mars", 0, 12), ("Merkur", 165, 170),
            ("Jupiter", 240, 250), ("Venera", 180, 195), ("Saturn", 300, 320)
        ]
        for (planet, lower, upper) in intervals {
            for (longitude, expected) in [(lower, 30.0), (lower + 0.000001, 45.0),
                                           (upper - 0.000001, 45.0), (upper, 30.0)] {
                var positions = syntheticPositions()
                positions[planet] = PlanetPosition(name: planet, longitude: longitude, speed: 1)
                XCTAssertEqual(Shadbala.saptaVargajaContribution(planet: planet, positions: positions, division: 1),
                               expected, "\(planet) at \(longitude)")
            }
        }
    }

    func testPL9CompatibilityMoonTaurusFirstThreeDegreesHaveZeroD1AwardOnly() {
        // The comparison spec explicitly identifies this as a PL9 defect.
        // It must remain visible in tests rather than masquerade as dignity.
        for (longitude, expected) in [(30.0, 0.0), (32.999999, 0.0), (33.0, 0.0),
                                       (33.000001, 45.0), (59.999999, 45.0)] {
            var positions = syntheticPositions()
            positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: longitude, speed: 1)
            XCTAssertEqual(Shadbala.saptaVargajaContribution(planet: "Mjesec", positions: positions, division: 1), expected)
            XCTAssertGreaterThan(Shadbala.saptaVargajaContribution(planet: "Mjesec", positions: positions, division: 2), 0)
        }
    }

    func testPL9CompatibilityDrigWaxingMoonExcludesExactOpposition() throws {
        var positions = syntheticPositions()
        positions["Sunce"] = PlanetPosition(name: "Sunce", longitude: 0, speed: 1)
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 179.999999, speed: 1)
        let before = try XCTUnwrap(Shadbala.drig(positions: positions)["Sunce"])
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 180, speed: 1)
        let exactly = try XCTUnwrap(Shadbala.drig(positions: positions)["Sunce"])
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 180.000001, speed: 1)
        let after = try XCTUnwrap(Shadbala.drig(positions: positions)["Sunce"])
        // Only the Moon's signed quarter-weight aspect on the Sun changes.
        XCTAssertEqual(before - exactly, 30, accuracy: 0.000001)
        XCTAssertEqual(exactly, after, accuracy: 0.000001)
    }

    func testPL9PrintedRankRoundsOnlyTheRankingKeyAndPreservesSelectionSwaps() {
        // Unequal precise ratios can tie once rounded. The first remaining
        // planet wins, even if its precise ratio is slightly lower.
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [1.491, 1.494, 1.50]), [3, 2, 1])
        // Moving the maximum to first place also moves the first tied planet
        // behind its peer: selection swaps are deliberately not a stable sort.
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [1.00, 1.00, 2.00]), [3, 2, 1])
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [2.00, 1.491, 1.494]), [1, 2, 3])
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [1.00, 1.00, 1.00]), [1, 2, 3])
    }

    private func syntheticPositions() -> [String: PlanetPosition] {
        Dictionary(uniqueKeysWithValues: Shadbala.planets.map {
            ($0, PlanetPosition(name: $0, longitude: 210, speed: 1))
        })
    }

    func testInvalidChartsAndHouseInputsCannotProducePartialStrengthTables() throws {
        let complete = try chart()
        XCTAssertThrowsError(try Shadbala.dig(chart: complete, houseCusps: []))
        var invalidCusps = (0..<12).map { Double($0) * 30 }
        invalidCusps[3] = .nan
        XCTAssertThrowsError(try Shadbala.dig(chart: complete, houseCusps: invalidCusps))
        var invalid = complete.positions
        invalid.removeValue(forKey: "Merkur")
        XCTAssertThrowsError(try Shadbala.sthana(chart: Chart(julianDay: complete.julianDay,
                                                              ascendantLongitude: complete.ascendantLongitude,
                                                              positions: invalid)))
        XCTAssertThrowsError(try Shadbala.drig(positions: invalid))
        invalid["Merkur"] = PlanetPosition(name: "Merkur", longitude: 10, speed: .nan)
        XCTAssertThrowsError(try Shadbala.drig(positions: invalid))
    }
}
