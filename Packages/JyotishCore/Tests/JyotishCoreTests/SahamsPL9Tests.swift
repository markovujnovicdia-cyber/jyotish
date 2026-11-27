import Foundation
import XCTest
@testable import JyotishCore

final class SahamsPL9Tests: XCTestCase {
    private let names = [
        "Punya", "Vidya", "Yasha", "Mitra", "Vivaha", "Preeti", "Putra", "Karma", "Vyapara", "Artha",
        "Labha", "Roga", "Matri", "Pitri", "Bandhu", "Bhratri", "Rajya", "Sastra", "Sraddha", "Paradesa"
    ]

    private struct Fixture: Decodable {
        let sourceRepository: String
        let sourceCommit: String
        let cases: [Case]
    }
    private struct Case: Decodable {
        let id: String
        let sourcePath: String
        let sourceSha256: String
        let isDay: Bool
        let ascendantLongitude: Double
        let positions: [String: Double]
        let expectedNonCuspSahams: [String: Double]
    }

    private func positions(_ longitudes: [String: Double] = [:]) -> [String: PlanetPosition] {
        let defaults: [String: Double] = [
            "Sunce": 10, "Mjesec": 50, "Mars": 80, "Merkur": 110,
            "Jupiter": 140, "Venera": 170, "Saturn": 200
        ]
        return Dictionary(uniqueKeysWithValues: defaults.map { name, value in
            (name, PlanetPosition(name: name, longitude: longitudes[name] ?? value, speed: 1))
        })
    }

    private func equalMidpoints(_ ascendant: Double) -> [Double] {
        (0..<12).map { Astro.normalize(ascendant + Double($0) * 30) }
    }

    private func result(ascendant: Double, isDay: Bool = true,
                        source: [String: PlanetPosition]? = nil,
                        convention: SahamsConvention = .parasharaLight) throws -> [String: Double] {
        try Sahams.calculate(ascendant: ascendant, positions: source ?? positions(),
                               isDay: isDay, convention: convention, houseCusps: equalMidpoints(ascendant))
    }

    func testIndependentPublishedDayAndNightAnglesMatchExistingNonCuspSahams() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9SahamsDayNight", withExtension: "json"))
        let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
        XCTAssertEqual(fixture.sourceRepository, "rhuan28/ganaka")
        XCTAssertEqual(fixture.sourceCommit, "08589fa0c0b2b75bb4c99303016f1c651f610035")
        XCTAssertEqual(fixture.cases.count, 3)
        XCTAssertEqual(fixture.cases.filter(\.isDay).count, 1)
        XCTAssertEqual(fixture.cases.filter { !$0.isDay }.count, 2)
        XCTAssertEqual(Sahams.order, names)
        for reference in fixture.cases {
            XCTAssertFalse(reference.sourcePath.isEmpty)
            XCTAssertEqual(reference.sourceSha256.count, 64)
            XCTAssertEqual(Set(reference.positions.keys), Set(Tajika.planets))
            XCTAssertEqual(Set(reference.expectedNonCuspSahams.keys), Set(names).subtracting(["Artha", "Labha", "Paradesa"]))
            let actual = try result(ascendant: reference.ascendantLongitude, isDay: reference.isDay,
                                      source: positions(reference.positions))
            XCTAssertEqual(actual.count, 20)
            XCTAssertEqual(Set(actual.keys), Set(names))
            // These source records contain printed planetary positions and
            // Sahams, not independent Sripati midpoints. The equal midpoint
            // array supplied above is only an unused validation placeholder:
            // none of the three cusp-dependent values is asserted here.
            for (name, expected) in reference.expectedNonCuspSahams {
                // Three rounded input angles plus the output allow 2″.
                // Mitra expands Punya into five independent inputs: 3″.
                let budget = (name == "Mitra" ? 3.0 : 2.0) / 3600
                XCTAssertEqual(Astro.signedDifference(try XCTUnwrap(actual[name]) - expected),
                               0, accuracy: budget, "\(reference.id)/\(name)")
            }
        }
    }

    func testDayNightOperandsOfTheCorrectedExistingNames() throws {
        let day = try result(ascendant: 230)
        let night = try result(ascendant: 230, isDay: false)
        // Hand-derived directed-arc examples, independent of the uploaded
        // chart: at night Punya/Vidya exchange, but Preeti itself is fixed.
        XCTAssertEqual(try XCTUnwrap(day["Preeti"]), 150, accuracy: 1e-10)
        XCTAssertEqual(try XCTUnwrap(night["Preeti"]), 340, accuracy: 1e-10)
        XCTAssertEqual(try XCTUnwrap(day["Putra"]), 350, accuracy: 1e-10)
        XCTAssertEqual(try XCTUnwrap(night["Putra"]), 140, accuracy: 1e-10)
        for values in [day, night] {
            XCTAssertEqual(try XCTUnwrap(values["Vyapara"]), 200, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(values["Bandhu"]), 320, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(values["Sraddha"]), 350, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(values["Vivaha"]), 200, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(values["Bhratri"]), 170, accuracy: 1e-10)
        }
        // Vyapara shares Karma's day operands, not its night reversal.
        XCTAssertEqual(day["Vyapara"], day["Karma"])
        XCTAssertEqual(try XCTUnwrap(night["Karma"]), 290, accuracy: 1e-10)
    }

    func testPLArcExcludesItsEndAndKeepsTheLegacyInclusiveArc() throws {
        let before = try result(ascendant: 169.999999)
        let endpoint = try result(ascendant: 170)
        XCTAssertEqual(try XCTUnwrap(before["Vivaha"]), 139.999999, accuracy: 1e-10)
        XCTAssertEqual(try XCTUnwrap(endpoint["Vivaha"]), 170, accuracy: 1e-10)
        for convention in [SahamsConvention.legacyPython, .tajikaRoga, .tajikaSripati] {
            let legacy = try result(ascendant: 170, convention: convention)
            XCTAssertEqual(try XCTUnwrap(legacy["Vivaha"]), 140, accuracy: 1e-10)
        }
        XCTAssertEqual(Sahams.arc(170, 200, 170), 140, accuracy: 1e-10)
        let zeroArc = try result(ascendant: 170, source: positions(["Saturn": 170]))
        XCTAssertEqual(try XCTUnwrap(zeroArc["Vivaha"]), 200, accuracy: 1e-10)

        let wrapped = positions(["Venera": 1, "Saturn": 359])
        XCTAssertEqual(try XCTUnwrap(result(ascendant: 0, source: wrapped)["Vivaha"]), 2, accuracy: 1e-10)
        XCTAssertEqual(try XCTUnwrap(result(ascendant: 1, source: wrapped)["Vivaha"]), 33, accuracy: 1e-10)
    }

    func testThreeHouseSahamsUseSuppliedMidpointsAndWholeSignLords() throws {
        let ascendant = 252.25
        var cusps = equalMidpoints(ascendant)
        cusps[1] = 291.85
        cusps[8] = 151.4 // Virgo midpoint; whole-sign house 9 is Leo.
        cusps[10] = 215.5 // Scorpio midpoint; whole-sign house 11 is Libra.
        let source = positions(["Sunce": 250, "Merkur": 20, "Saturn": 344])
        for isDay in [true, false] {
            let actual = try Sahams.calculate(ascendant: ascendant, positions: source, isDay: isDay,
                                                convention: .parasharaLight, houseCusps: cusps)
            XCTAssertEqual(try XCTUnwrap(actual["Artha"]), 200.1, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(actual["Paradesa"]), 153.65, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(actual["Labha"]), 327.75, accuracy: 1e-10)
        }
    }

    func testHouseLordSignCountDoesNotRoundUpAtAnAscendantBoundary() throws {
        let ascendant = 30.0.nextDown // Still Aries; house 2 is Taurus.
        let cusps = equalMidpoints(ascendant)
        XCTAssertEqual(cusps[1], 60) // Floating addition alone rounds here.
        let actual = try Sahams.calculate(ascendant: ascendant, positions: positions(), isDay: true,
                                            convention: .parasharaLight, houseCusps: cusps)
        // Use Taurus's Venus (170°), not Gemini's Mercury (110°), even
        // though the separate supplied house-2 midpoint rounds to 60°.
        XCTAssertEqual(try XCTUnwrap(actual["Artha"]), 280, accuracy: 1e-10)
    }

    func testNewProfileRequiresValidMidpointsAndDoesNotReplaceLegacyDefaults() throws {
        let source = positions()
        XCTAssertThrowsError(try Sahams.calculate(ascendant: 230, positions: source, isDay: false,
                                                   convention: .parasharaLight))
        var invalid = equalMidpoints(230)
        invalid[10] = .nan
        for cusps in [[], Array(invalid.prefix(11)), invalid, equalMidpoints(230) + [0]] {
            XCTAssertThrowsError(try Sahams.calculate(ascendant: 230, positions: source, isDay: false,
                                                       convention: .parasharaLight, houseCusps: cusps))
        }
        let implicit = try Sahams.calculate(ascendant: 230, positions: source, isDay: false)
        let explicit = try Sahams.calculate(ascendant: 230, positions: source, isDay: false, convention: .legacyPython)
        XCTAssertEqual(implicit, explicit)
        for convention in [SahamsConvention.legacyPython, .tajikaRoga, .tajikaSripati] {
            let legacy = try result(ascendant: 230, isDay: false, convention: convention)
            XCTAssertEqual(try XCTUnwrap(legacy["Preeti"]), 220, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(legacy["Vyapara"]), 110, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(legacy["Putra"]), 350, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(legacy["Bandhu"]), 170, accuracy: 1e-10)
            XCTAssertEqual(try XCTUnwrap(legacy["Sraddha"]), 140, accuracy: 1e-10)
        }
    }
}
