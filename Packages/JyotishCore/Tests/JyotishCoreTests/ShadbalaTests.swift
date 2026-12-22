import Foundation
import XCTest
@testable import JyotishCore

final class ShadbalaTests: XCTestCase {
    private func chart() throws -> Chart {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.0 + 22.0 / 60,
                                    nodeConvention: .swissSidereal,
                                    timeConvention: .currentSwiss)
    }

    func testFiveSthanaComponentsFromFirstTwoDegreesOfAries() throws {
        // BPHS 6, 27.1–6. Six Mars divisions and one solar hora.
        // All temporary relations are inimical. Mars has mulatrikona in D1.
        let positions = Dictionary(uniqueKeysWithValues: Shadbala.planets.map {
            ($0, PlanetPosition(name:$0, longitude:2, speed:1))
        })
        let actual = try Shadbala.sthana(chart:Chart(julianDay:2451545, ascendantLongitude:0, positions:positions))
        let sapta = [75.0,30,202.5,30,52.5,24.375,13.125]
        let distances = [172.0,149,116,17,87,175,18]
        for (i,name) in Shadbala.planets.enumerated() {
            let value = try XCTUnwrap(actual[name])
            let parity = [1,5].contains(i) ? 0.0 : 30
            let decan = [0,2,4].contains(i) ? 15.0 : 0
            XCTAssertEqual(value.uchcha, distances[i]/3, accuracy:1e-10)
            XCTAssertEqual(value.saptaVargaja, sapta[i],name)
            XCTAssertEqual(value.ojhayugma, parity)
            XCTAssertEqual(value.kendradi, 60)
            XCTAssertEqual(value.drekkana, decan)
            XCTAssertEqual(value.total, distances[i]/3 + sapta[i] + parity + 60 + decan, accuracy:1e-10)
        }
    }

    func testDigUsesActualCardinalsAndShortestArc() throws {
        let chart = try chart()
        let cusps = try Ephemeris.sripatiCusps(julianDay: chart.julianDay, latitude: 45.45,
                                               longitude: 16.0 + 22.0 / 60,
                                               timeConvention: .currentSwiss)
        let actual = try Shadbala.dig(chart: chart, houseCusps: cusps)
        for (i,name) in Shadbala.planets.enumerated() {
            let zero = [4,10,4,7,7,10,1][i]
            let delta = abs(chart.positions[name]!.longitude - cusps[zero-1])
            XCTAssertEqual(try XCTUnwrap(actual[name]), min(delta,360-delta)/3, accuracy:1e-10)
        }
        let equalCusps = (0..<12).map { Astro.normalize(chart.ascendantLongitude + Double($0) * 30) }
        let wrongHouseSystem = try Shadbala.dig(chart: chart, houseCusps: equalCusps)
        XCTAssertGreaterThan(abs(try XCTUnwrap(actual["Sunce"]) - XCTUnwrap(wrongHouseSystem["Sunce"])), 1)
    }

    func testNaisargikaIsExactSevenths() throws {
        for (i,name) in ["Saturn","Mars","Merkur","Jupiter","Venera","Mjesec","Sunce"].enumerated() {
            XCTAssertEqual(try XCTUnwrap(Shadbala.naisargika[name]), 60 * Double(i + 1) / 7)
        }
    }

    func testDrigWeightsOnOpposition() throws {
        for (source, expected) in ["Mars": -15.0,"Saturn": -15,"Jupiter": 60,"Venera": 15,"Merkur": 60] {
            var positions = syntheticPositions()
            positions[source] = PlanetPosition(name: source, longitude: 30, speed: 1)
            XCTAssertEqual(try Shadbala.drig(positions: positions)["Sunce"], expected, source)
        }
    }

    func testHoraAndParashariDrekkanaAtSegmentBoundaries() {
        for (longitude, sign) in [(0.0, 4), (14.999999, 4), (15.0, 3), (15.000001, 3), (29.999999, 3),
                                  (30.0, 3), (44.999999, 3), (45.0, 4), (59.999999, 4)] {
            XCTAssertEqual(Shadbala.vargaSign(longitude: longitude, division: 2), sign)
        }
        for sign in stride(from: 0, to: 12, by: 2) {
            let endpoint = Double(sign) * 30 + 15
            XCTAssertEqual(Shadbala.vargaSign(longitude: endpoint - 0.000001, division: 2), 4)
            XCTAssertEqual(Shadbala.vargaSign(longitude: endpoint, division: 2), 3)
            XCTAssertEqual(Shadbala.vargaSign(longitude: endpoint + 0.000001, division: 2), 3)
        }
        for (longitude, sign) in [(0.0, 0), (9.999999, 0), (10.0, 4), (20.0, 8),
                                  (30.0, 1), (40.0, 5), (50.0, 9)] {
            XCTAssertEqual(Shadbala.vargaSign(longitude: longitude, division: 3), sign)
        }
    }

    func testTrimsamsaEndpointsOpenNextSegment() {
        for (longitude, sign) in [(0.0, 0), (4.999999, 0), (5.0, 10), (5.000001, 10),
                                  (10.0, 8), (10.000001, 8), (18.0, 2), (18.000001, 2),
                                  (25.0, 6), (25.000001, 6), (29.999999, 6), (30.0, 1),
                                  (35.0, 5), (35.000001, 5), (42.0, 11), (42.000001, 11),
                                  (50.0, 9), (50.000001, 9), (55.0, 7), (55.000001, 7),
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
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 105), 22.5)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 135), 45)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 150), 0)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 150.000001), 0.000002, accuracy: 1e-10)
        XCTAssertEqual(Shadbala.directedAspectStrength(planet: "Jupiter", angle: 270), 15)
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

    func testMoolatrikonaIncludesStart() {
        // This is specifically D1 Saptavargaja, not general dignity/status.
        let intervals: [(String, Double, Double)] = [
            ("Sunce", 120, 140), ("Mars", 0, 12), ("Merkur", 165, 170),
            ("Jupiter", 240, 250), ("Venera", 180, 195), ("Saturn", 300, 320)
        ]
        for (planet, lower, upper) in intervals {
            for (longitude, expected) in [(lower, 45.0), (lower + 0.000001, 45.0),
                                           (upper - 0.000001, 45.0), (upper, 30.0)] {
                var positions = syntheticPositions()
                positions[planet] = PlanetPosition(name: planet, longitude: longitude, speed: 1)
                XCTAssertEqual(Shadbala.saptaVargajaContribution(planet: planet, positions: positions, division: 1),
                               expected, "\(planet) at \(longitude)")
            }
        }
    }

    func testMoonInTaurusUsesNormalDignities() {
        for (longitude, expected) in [(30.0, 3.75), (32.999999, 3.75), (33.0, 45.0),
                                       (33.000001, 45.0), (59.999999, 45.0)] {
            var positions = syntheticPositions()
            positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: longitude, speed: 1)
            XCTAssertEqual(Shadbala.saptaVargajaContribution(planet: "Mjesec", positions: positions, division: 1), expected)
            XCTAssertGreaterThan(Shadbala.saptaVargajaContribution(planet: "Mjesec", positions: positions, division: 2), 0)
        }
    }

    func testDrigWaxingMoonExcludesExactOpposition() throws {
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

    func testRankKeepsFullPrecisionAndStableTies() {
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [1.491, 1.494, 1.50]), [3, 2, 1])
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [1.00, 1.00, 2.00]), [2, 3, 1])
        XCTAssertEqual(Shadbala.printedRanks(requiredRatios: [2.00, 1.491, 1.494]), [1, 3, 2])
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
