import Foundation
import XCTest
@testable import JyotishCore

final class SahamaConclusionTests: XCTestCase {
    private func context(_ overrides: [String: Double], ascendant: Double = 120,
                         visibility: [String: Bool] = [:]) -> SahamaChartContext {
        let positions = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { name in
            (name, PlanetPosition(name: name, longitude: overrides[name] ?? 340, speed: 1))
        })
        return SahamaChartContext(chart: Chart(julianDay: 2451545,
            ascendantLongitude: ascendant, positions: positions), isDay: true,
            latitude: 45.45, longitude: 16.366666667,
            houseCusps: (0..<12).map { Astro.normalize(ascendant + Double($0 * 30)) },
            heliacalVisibility: visibility)
    }

    func testPreviouslyUnresolvedDignityGetsTheExplicitRomakaWeaknessBranchOnce() throws {
        // Mars at 3 Gemini aspects Leo rising but has none of the five
        // dignities. Aries5 has Mars's contact, but no benefic contact:
        // the text's reverse of the strength condition is therefore known.
        let chart = context(["Mars": 63])
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: chart, natalContext: chart, natalLongitude: 5)
        XCTAssertEqual(result.annualStrength.conclusion, .weak)
        XCTAssertTrue(result.annualStrength.dignities.isEmpty)
        XCTAssertTrue(result.annualStrength.aspectsAscendant)
        XCTAssertEqual(result.rules.first { $0.id == "Romaka.SahamaStrength" }?.status, .notSatisfied)
        let reverse = try XCTUnwrap(result.rules.first { $0.id == "Romaka.SahamaWeakness" })
        XCTAssertEqual(reverse.status, .satisfied)
        XCTAssertEqual(reverse.effect, .limits)
        XCTAssertEqual(result.rules.first { $0.id == "Nilakantha.NatalGate" }?.status, .notSatisfied)
        XCTAssertEqual(result.classification, .weaklySupported)
        let strengthVotes = result.indexContributions.filter { $0.criterion == "lordStrength" }
        XCTAssertEqual(strengthVotes.count, 1, "The reciprocal branch cannot double the same strength observation")
        let vote = try XCTUnwrap(strengthVotes.first)
        XCTAssertEqual(vote.weight, 1)
        XCTAssertFalse(vote.supporting)
        XCTAssertTrue(vote.ruleIDs.contains("Romaka.SahamaWeakness"))
    }

    func testSantapaHasAdverseQualityWithBothOwnerBeneficAndOppositeConditions() throws {
        var supportedPoints = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        supportedPoints["Venera"] = 35
        let supported = context(supportedPoints, ascendant: 30, visibility: ["Venera": true])
        let opposite = context(Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) }),
                               ascendant: 30, visibility: ["Venera": false])
        for (chart, supportExpected) in [(supported, true), (opposite, false)] {
            let result = try SahamaManifestationEngine.evaluate(sahamID: "Santapa", longitude: 35,
                context: chart, natalContext: chart, natalLongitude: 35)
            XCTAssertEqual(result.rules.first { $0.id == "Specific.Santapa.OwnerAndBenefic" }?.status,
                           supportExpected ? .satisfied : .notSatisfied)
            XCTAssertEqual(result.rules.first { $0.id == "Specific.Santapa.AdverseQuality" }?.status, .satisfied)
            XCTAssertEqual(result.quality, .unfavorable,
                           "Hayanaratna p413 note77 gives adverse results in both branches")
            XCTAssertTrue(result.conflicts.isEmpty,
                          "Two adverse alternatives are not a conflict of good and bad quality")
        }
    }

    func testAllSeventyFiveConclusionsAreComputedInNatalAnnualAndMonthlyFrames() throws {
        let names = PlanetaryStrength.planets
        let longitudes = [128.1666666667, 192.1666666667, 100.0, 220, 200, 150, 310]
        func rotated(_ rotation: Double, ascendant: Double) -> SahamaChartContext {
            context(Dictionary(uniqueKeysWithValues: zip(names, longitudes).map {
                ($0.0, Astro.normalize($0.1 + rotation))
            }), ascendant: Astro.normalize(ascendant))
        }
        func check(_ rows: [SahamaAnalysisResult], frame: String) throws {
            XCTAssertEqual(rows.count, 75, frame)
            for row in rows {
                let id = "\(frame):\(row.id)"
                XCTAssertNotNil(row.calculation.longitude, id)
                let strength = try XCTUnwrap(row.strength, id)
                XCTAssertNotNil(strength.panchavargiya, id)
                XCTAssertNotNil(strength.harsha, id)
                let assessment = try XCTUnwrap(row.manifestation, id)
                XCTAssertNotEqual(assessment.classification, .insufficientData, id)
                XCTAssertNotNil(assessment.natalStrength, id)
                XCTAssertEqual(row.aspects.count, 7, "\(id): hiding aspects must not remove them from calculations")
            }
        }
        for rotation in [0.0, 47, 193] {
            let birth = rotated(rotation, ascendant: 13 + rotation)
            let annualContext = rotated(rotation + 17, ascendant: 103 + rotation)
            let monthlyContext = rotated(rotation + 29, ascendant: 163 + rotation)
            let natal = try SahamaAnalysisEngine.analyze(context: birth, natalContext: birth,
                frame: .natal, calculateTiming: false)
            let annual = try SahamaAnalysisEngine.analyze(context: annualContext, natalContext: birth,
                frame: .annual, calculateTiming: false)
            let monthly = try SahamaAnalysisEngine.analyze(context: monthlyContext, natalContext: birth,
                frame: .monthly, annualReport: annual, calculateTiming: false)
            try check(natal.rows, frame: "natal-\(rotation)")
            try check(annual.rows, frame: "annual-\(rotation)")
            try check(monthly.rows, frame: "monthly-\(rotation)")
            try check(monthly.fixedAnnualRows, frame: "annual-in-monthly-\(rotation)")
        }
    }

    func testGenuinelyMissingNatalInputStillRemainsIncomplete() throws {
        let chart = context(["Mars": 15], ascendant: 90)
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: chart)
        XCTAssertEqual(result.annualStrength.conclusion, .strong)
        XCTAssertNil(result.natalStrength)
        XCTAssertEqual(result.classification, .insufficientData)
        XCTAssertFalse(result.isComplete)
        XCTAssertEqual(result.rules.first { $0.id == "Nilakantha.NatalGate" }?.status, .insufficientData)
    }
}
