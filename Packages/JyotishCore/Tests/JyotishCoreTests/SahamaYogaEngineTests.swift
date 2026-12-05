import XCTest
@testable import JyotishCore

final class SahamaYogaEngineTests: XCTestCase {
    private func context(_ replacements: [String: (Double, Double)] = [:], ascendant: Double = 150) -> SahamaChartContext {
        let defaults: [String: (Double, Double)] = [
            "Sunce": (280, 1), "Mjesec": (41, 13), "Merkur": (130, 1.2),
            "Venera": (201, 1.1), "Mars": (67, 0.6), "Jupiter": (342, 0.08), "Saturn": (196, 0.03)
        ]
        let points = defaults.merging(replacements, uniquingKeysWith: { _, replacement in replacement })
        let positions = Dictionary(uniqueKeysWithValues: points.map { name, point in
            (name, PlanetPosition(name: name, longitude: point.0, speed: point.1))
        })
        return SahamaChartContext(chart: Chart(julianDay: 2451545, ascendantLongitude: ascendant,
                                               positions: positions), isDay: true)
    }

    private func row(_ name: String, lord: String, other: String,
                     context: SahamaChartContext) throws -> SahamaYogaAssessment {
        try XCTUnwrap(SahamaYogaEngine.evaluate(context: context, sahamaLord: lord)
            .first { $0.name == name && $0.counterpart == other })
    }

    func testNaktaMatchesHayanaratnaExampleIncludingEqualEndDegree() throws {
        // Hāyanaratna 3.5, pp277–279 / ST2.26–27: Mercury10Leo,
        // Jupiter12Pisces, Moon11 or12Taurus/Sagittarius.
        for moon in [41.0, 42.0, 251.0, 252.0] {
            let example = context(["Mjesec": (moon, 13)])
            let result = try row("Nakta", lord: "Merkur", other: "Jupiter", context: example)
            XCTAssertEqual(result.found, true)
            XCTAssertTrue(result.helpers.contains("Mjesec"))
            XCTAssertTrue(result.isConfirmedActive)
            XCTAssertEqual(result.sourceReferences.first?.chapter, "3.5")
        }
    }

    func testNaktaAllowsReverseLightDirectionAndEffectiveAbsenceOutsideOrbs() throws {
        // Gansten fn20 rejects restricting the giver to the faster principal.
        let reverse = context(["Merkur": (132, 1.2), "Jupiter": (340, 0.08)])
        XCTAssertEqual(try row("Nakta", lord: "Merkur", other: "Jupiter", context: reverse).found, true)
        // Yādava's independent example, TYS6.15, p281: opposition by sign
        // but 10° apart, outside both Mercury7° and Jupiter9°.
        let outside = context(["Merkur": (152, 1.2), "Jupiter": (342, 0.08), "Mjesec": (97, 13)])
        let result = try row("Nakta", lord: "Jupiter", other: "Merkur", context: outside)
        XCTAssertEqual(result.found, true)
        XCTAssertTrue(result.helpers.contains("Mjesec"))
    }

    func testYamayaMatchesIndianOppositeSidesExampleRatherThanTwoApplications() throws {
        // Hāyanaratna3.6 p283, ST2.29–30: Moon6Taurus,
        // Venus16Aries, Jupiter10Cancer. Venus is already above Jupiter.
        let example = context(["Mjesec": (36, 13), "Venera": (16, 1.1), "Jupiter": (100, 0.08)])
        let result = try row("Yamaya", lord: "Venera", other: "Mjesec", context: example)
        XCTAssertEqual(result.found, true)
        XCTAssertTrue(result.helpers.contains("Jupiter"))
        XCTAssertEqual(result.sourceReferences.first?.chapter, "3.6")
    }

    func testActualMotionSelectsMediatorRatherThanFixedPlanetRank() throws {
        let slowMoon = context(["Mjesec": (41, 0.05)])
        let nakta = try row("Nakta", lord: "Merkur", other: "Jupiter", context: slowMoon)
        XCTAssertFalse(nakta.helpers.contains("Mjesec"))
        let fasterJupiter = context(["Mjesec": (36, 13), "Venera": (16, 0.05), "Jupiter": (100, 0.08)])
        let yamaya = try row("Yamaya", lord: "Venera", other: "Mjesec", context: fasterJupiter)
        XCTAssertFalse(yamaya.helpers.contains("Jupiter"))
    }

    func testRaddaAndDuttotaPositiveSourceConditionsPreserveUnknownAbsence() throws {
        // Hāyanaratna3.13 pp343–347: Sun7Libra and Saturn9Aries
        // both fallen, with own-sign Mars6Aries helping Saturn.
        let example = context(["Sunce": (187, 1), "Saturn": (9, -0.03), "Mars": (6, 0.6)], ascendant: 120)
        XCTAssertEqual(try row("Radda", lord: "Sunce", other: "Saturn", context: example).found, true)
        let aid = try row("Duttota", lord: "Sunce", other: "Saturn", context: example)
        XCTAssertEqual(aid.found, true)
        XCTAssertTrue(aid.helpers.contains("Mars"))
        let unresolved = try row("Tambira", lord: "Sunce", other: "Saturn", context: example)
        XCTAssertNil(unresolved.found)
        XCTAssertEqual(unresolved.verification, .unverified)
    }

    func testAllSixteenRemainVisibleAndCompatibilityDoesNotInventMissingFamilies() {
        let input = context()
        for method in [SahamaMethod.balabhadra, .compatibility] {
            let rows = SahamaYogaEngine.evaluate(context: input, sahamaLord: "Merkur", method: method)
            XCTAssertEqual(Set(rows.map(\.name)), Set(SahamaYogaEngine.names))
            XCTAssertEqual(Set(rows.map(\.id)).count, rows.count)
        }
        let compat = SahamaYogaEngine.evaluate(context: input, sahamaLord: "Merkur", method: .compatibility)
        XCTAssertTrue(compat.filter { $0.name == "Nakta" || $0.name == "Yamaya" }.allSatisfy { $0.found == nil })
        XCTAssertTrue(compat.allSatisfy { !$0.isConfirmedActive })
        let missing = SahamaChartContext(chart: Chart(julianDay: 2451545, ascendantLongitude: 0, positions: [:]), isDay: true)
        let unavailable = SahamaYogaEngine.evaluate(context: missing, sahamaLord: "Mars")
        XCTAssertEqual(unavailable.count, 16)
        XCTAssertTrue(unavailable.allSatisfy { $0.found == nil })
    }
}
