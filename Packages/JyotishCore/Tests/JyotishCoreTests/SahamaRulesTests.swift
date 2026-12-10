import Foundation
import XCTest
@testable import JyotishCore

final class SahamaRulesTests: XCTestCase {
    private func context(_ overrides: [String: Double], ascendant: Double = 0,
                         visibility: [String: Bool] = [:]) -> SahamaChartContext {
        let positions = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { name in
            (name, PlanetPosition(name: name, longitude: overrides[name] ?? 340, speed: 1))
        })
        return SahamaChartContext(chart: Chart(julianDay: 2451545,
            ascendantLongitude: ascendant, positions: positions), isDay: true,
            heliacalVisibility: visibility)
    }

    func testSamarasimhaDignityWithoutAscendantAspectIsNotStrong() throws {
        // Hāyanaratna4.6 p395 explicitly compares many dignities/no ascendant
        // aspect with few dignities/an ascendant aspect. Aries and Taurus
        // have no Tajika sign aspect; Aries and Cancer have a square.
        let without = try SahamaStrengthEngine.evaluate(longitude: 5,
            context: context(["Mars": 15], ascendant: 30))
        let with = try SahamaStrengthEngine.evaluate(longitude: 5,
            context: context(["Mars": 15], ascendant: 90))
        XCTAssertTrue(without.dignities.contains("Vlastiti znak"))
        XCTAssertEqual(without.conclusion, .weak)
        XCTAssertEqual(with.conclusion, .strong)
        XCTAssertEqual(with.panchavargiya, without.panchavargiya)
        XCTAssertNil(with.isCombust)
        XCTAssertNil(with.heliacallyRisen)
    }

    func testOwnTajikaDecanAloneCompletesTheFifthDignity() throws {
        // Mars at 15 Gemini is in its own Tajika face, but not its own sign,
        // exaltation, Hudda (Jupiter) or Navamsha (Aquarius/Saturn). From
        // Gemini it aspects Leo rising. H2.5 pp191–193 supplies this face.
        let result = try SahamaStrengthEngine.evaluate(longitude: 5,
            context: context(["Mars": 75], ascendant: 120))
        XCTAssertEqual(result.dignities, ["Vlastiti dekan"])
        XCTAssertTrue(result.aspectsAscendant)
        XCTAssertEqual(result.conclusion, .strong)
        let noAspect = try SahamaStrengthEngine.evaluate(longitude: 5,
            context: context(["Mars": 75], ascendant: 90))
        XCTAssertEqual(noAspect.dignities, result.dignities)
        XCTAssertFalse(noAspect.aspectsAscendant)
        XCTAssertEqual(noAspect.conclusion, .weak)
    }

    func testAscendantAspectWithNoneOfAllFiveDignitiesIsWeak() throws {
        // Mars at 3 Gemini has Mercury's Hudda, Jupiter's face and Venus's
        // Navamsha. All five are checked; H2.5 p187 says a planet without
        // dignity is not strong. Its ascendant aspect cannot supply dignity.
        let result = try SahamaStrengthEngine.evaluate(longitude: 5,
            context: context(["Mars": 63], ascendant: 120))
        XCTAssertTrue(result.dignities.isEmpty)
        XCTAssertTrue(result.aspectsAscendant)
        XCTAssertEqual(result.conclusion, .weak)
    }

    func testSharedDecanTableKeepsAllThirtySixTajikaFaces() {
        let table = [
            ["Mars", "Sunce", "Venera"], ["Merkur", "Mjesec", "Saturn"],
            ["Jupiter", "Mars", "Sunce"], ["Venera", "Merkur", "Mjesec"],
            ["Saturn", "Jupiter", "Mars"], ["Sunce", "Venera", "Merkur"],
            ["Mjesec", "Saturn", "Jupiter"], ["Mars", "Sunce", "Venera"],
            ["Merkur", "Mjesec", "Saturn"], ["Jupiter", "Mars", "Sunce"],
            ["Venera", "Merkur", "Mjesec"], ["Saturn", "Jupiter", "Mars"]
        ]
        for sign in 0..<12 {
            for decan in 0..<3 {
                for degree in [Double(decan * 10), Double(decan * 10) + 9.999999] {
                    XCTAssertEqual(PlanetaryStrength.decanLord(sign: sign, degree: degree), table[sign][decan])
                }
            }
        }
    }

    func testMissingNatalIsIncompleteNotWeakDespiteAnnualSupport() throws {
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: context(["Mars": 6], ascendant: 90))
        XCTAssertEqual(result.annualStrength.conclusion, .strong)
        XCTAssertNil(result.natalStrength)
        XCTAssertEqual(result.classification, .insufficientData)
        XCTAssertFalse(result.isComplete)
        XCTAssertEqual(result.rules.first { $0.id == "Nilakantha.NatalGate" }?.status, .insufficientData)
    }

    func testNatalGateRequiresCombinedWeaknessNotOneWeakIndicator() throws {
        let annual = context(["Mars": 6], ascendant: 90)
        let ownerContact = context(["Mars": 6], ascendant: 30)
        let noSupport = context(["Mars": 15], ascendant: 30)
        let partial = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: annual, natalContext: ownerContact, natalLongitude: 5)
        let allWeak = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: annual, natalContext: noSupport, natalLongitude: 5)
        XCTAssertEqual(partial.natalStrength?.conclusion, .weak)
        XCTAssertEqual(partial.rules.first { $0.id == "Nilakantha.NatalGate" }?.status, .notSatisfied)
        XCTAssertNotEqual(partial.classification, .limited)
        XCTAssertEqual(allWeak.rules.first { $0.id == "Nilakantha.NatalGate" }?.status, .satisfied)
        XCTAssertEqual(allWeak.classification, .limited)
    }

    func testRomakaBlockNeedsBothEighthConjunctionAndVerifiedMaleficIthasala() throws {
        // Aries rising: Mars rules the eighth (Scorpio) and occupies the lot.
        // The conjunction alone is not the compound prohibition in p395.
        let chart = context(["Mars": 6, "Saturn": 1])
        let unknown = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: chart, natalContext: chart, natalLongitude: 5)
        XCTAssertEqual(unknown.rules.first { $0.id == "Romaka.EighthAndMaleficIthasala" }?.status, .insufficientData)
        let without = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: chart, natalContext: chart, natalLongitude: 5, verifiedSahamaIthasalaWith: [])
        XCTAssertNotEqual(without.classification, .limited)
        let both = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: chart, natalContext: chart, natalLongitude: 5, verifiedSahamaIthasalaWith: ["Saturn"])
        XCTAssertEqual(both.classification, .limited)
        // With no eighth-house conjunction, an unknown second operand must
        // not become a prohibition (false AND unknown is false).
        let noConj = context(["Mars": 170])
        let falseFirst = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: noConj)
        XCTAssertEqual(falseFirst.rules.first { $0.id == "Romaka.EighthAndMaleficIthasala" }?.status, .notSatisfied)
    }

    func testBeneficCancelsRomakaBadHouseQualityWithoutDeletingTrace() throws {
        // Mars in Virgo is in house6 for Aries rising. Jupiter5Sagittarius
        // trines the lot5Aries exactly; p395 explicitly cancels misfortune.
        let chart = context(["Mars": 170, "Jupiter": 245])
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Punya", longitude: 5,
            context: chart, natalContext: chart, natalLongitude: 5)
        XCTAssertEqual(result.rules.first { $0.id == "Romaka.RuinousLord" }?.status, .satisfied)
        XCTAssertEqual(result.rules.first { $0.id == "Romaka.BeneficCancellation" }?.status, .satisfied)
        XCTAssertTrue(result.overriddenRuleIDs.contains("Romaka.RuinousLord"))
        XCTAssertNotEqual(result.quality, .unfavorable)
    }

    func testBandhanaSpecificOwnerRuleOverridesGenericStrengthSupport() throws {
        // All other planets in Gemini cannot contact Taurus by a Tajika sign
        // aspect. Venus5Taurus is the only contact and owns this lot.
        var points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        points["Venera"] = 35
        let chart = context(points, ascendant: 30, visibility: ["Venera": true])
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Bandhana", longitude: 35,
            context: chart, natalContext: chart, natalLongitude: 35)
        XCTAssertEqual(result.rules.first { $0.id == "Romaka.SahamaStrength" }?.status, .satisfied)
        XCTAssertEqual(result.rules.first { $0.id == "Specific.Bandhana.OwnerContact" }?.status, .satisfied)
        XCTAssertEqual(result.supportingRuleCount, 0)
        XCTAssertEqual(result.quality, .favorable)
        XCTAssertEqual(result.classification, .weaklySupported)
        XCTAssertEqual(result.technicalIndex, 0)
    }

    func testTechnicalIndexDeduplicatesRulesSharingTheSamePointSupportEvidence() throws {
        var points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        points["Venera"] = 35
        let chart = context(points, ascendant: 30, visibility: ["Venera": true])
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Preeti", longitude: 35,
            context: chart, natalContext: chart, natalLongitude: 35)
        let contribution = try XCTUnwrap(result.indexContributions.first { $0.criterion == "pointSupport" })
        XCTAssertEqual(contribution.weight, 1)
        XCTAssertGreaterThanOrEqual(contribution.ruleIDs.count, 3)
        XCTAssertEqual(result.indexContributions.filter { $0.criterion == "pointSupport" }.count, 1)
        let disabled = try SahamaManifestationEngine.evaluate(sahamID: "Preeti", longitude: 35,
            context: chart, natalContext: chart, natalLongitude: 35,
            indexConfiguration: SahamaIndexConfiguration(enabled: false))
        XCTAssertNil(disabled.technicalIndex)
        XCTAssertEqual(disabled.classification, result.classification)
    }

    func testClassicalHalvesDistinguishConjunctionFromAspect() throws {
        // Saturn5Aries conjunct; Venus5Leo trine. ST3.33: first adverse,
        // then good. Moving both to trines removes the conjunction condition.
        let chart = context(["Saturn": 5, "Venera": 125, "Mars": 190, "Sunce": 250,
                             "Mjesec": 250, "Merkur": 250, "Jupiter": 250])
        let mixed = try SahamaManifestationEngine.evaluate(sahamID: "Mitra", longitude: 5,
            context: chart, natalContext: chart, natalLongitude: 5)
        XCTAssertEqual(mixed.firstHalfQuality, .unfavorable)
        XCTAssertEqual(mixed.secondHalfQuality, .favorable)
        let aspectOnly = context(["Saturn": 95, "Venera": 125, "Mars": 190, "Sunce": 250,
                                  "Mjesec": 250, "Merkur": 250, "Jupiter": 250])
        let noConjunction = try SahamaManifestationEngine.evaluate(sahamID: "Mitra", longitude: 5,
            context: aspectOnly)
        XCTAssertNil(noConjunction.firstHalfQuality)
        XCTAssertNil(noConjunction.secondHalfQuality)
    }

    func testUndesirableSymbolismDoesNotTurnStrongSupportIntoGoodOutcome() throws {
        var points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        // In the own orb without the separate exact ascendant-lord occupation.
        points["Venera"] = 36
        let chart = context(points, ascendant: 30, visibility: ["Venera": true])
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Vyasana", longitude: 35,
            context: chart, natalContext: chart, natalLongitude: 35)
        XCTAssertEqual(result.symbolism, .undesirable)
        XCTAssertEqual(result.annualStrength.conclusion, .strong)
        XCTAssertEqual(result.classification, .supported)
        XCTAssertEqual(result.quality, .unfavorable)
        XCTAssertTrue(result.rules.allSatisfy { !$0.rule.source.pages.isEmpty })
    }

    func testGhataSupportDoesNotBecomeAFavorableOutcome() throws {
        // Venus is strong and the sole contact to the lot. Support for Ghata
        // (violent killing) must keep its adverse quality, just as for Vyasana.
        var points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        points["Venera"] = 36
        let chart = context(points, ascendant: 30, visibility: ["Venera": true])
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Ghata", longitude: 35,
            context: chart, natalContext: chart, natalLongitude: 35)
        XCTAssertEqual(result.symbolism, .undesirable)
        XCTAssertEqual(result.annualStrength.conclusion, .strong)
        XCTAssertEqual(result.classification, .supported)
        XCTAssertEqual(result.quality, .unfavorable)
    }

    func testGhataLimitationHasFavorableQuality() throws {
        // No planet in Gemini contacts the Taurus lot. Its weak lord and
        // missing natal support limit the unwanted event rather than imply it.
        let points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        let chart = context(points, ascendant: 30)
        let result = try SahamaManifestationEngine.evaluate(sahamID: "Ghata", longitude: 35,
            context: chart, natalContext: chart, natalLongitude: 35)
        XCTAssertEqual(result.symbolism, .undesirable)
        XCTAssertEqual(result.annualStrength.conclusion, .weak)
        XCTAssertEqual(result.supportingRuleCount, 0)
        XCTAssertEqual(result.classification, .limited)
        XCTAssertEqual(result.quality, .favorable)
    }

    func testSupportForNeutralAndContextualMattersDoesNotAssertGoodFortune() throws {
        var points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        points["Venera"] = 36
        let chart = context(points, ascendant: 30, visibility: ["Venera": true])
        for id in ["Pitri", "Rajya"] {
            let result = try SahamaManifestationEngine.evaluate(sahamID: id, longitude: 35,
                context: chart, natalContext: chart, natalLongitude: 35)
            XCTAssertEqual(result.classification, .supported, id)
            XCTAssertEqual(result.quality, .contextual, id)
        }
        XCTAssertEqual(SahamaManifestationEngine.symbolism(sahamID: "Pitri"), .neutral)
        XCTAssertEqual(SahamaManifestationEngine.symbolism(sahamID: "Rajya"), .contextual)
    }

    func testAllClassicalAssessmentsUseCatalogueSymbolismAndAliasesKeepTheirRules() throws {
        var points = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 80.0) })
        points["Venera"] = 36
        let chart = context(points, ascendant: 30, visibility: ["Venera": true])
        XCTAssertEqual(SahamaCatalog.classical.count, 75)
        for definition in SahamaCatalog.classical {
            let canonical = try SahamaManifestationEngine.evaluate(sahamID: definition.id, longitude: 35,
                context: chart, natalContext: chart, natalLongitude: 35)
            XCTAssertEqual(canonical.symbolism.rawValue, definition.symbolism.rawValue, definition.id)
            for alias in definition.aliases {
                let result = try SahamaManifestationEngine.evaluate(sahamID: alias, longitude: 35,
                    context: chart, natalContext: chart, natalLongitude: 35)
                XCTAssertEqual(result.symbolism, canonical.symbolism, alias)
                XCTAssertEqual(result.classification, canonical.classification, alias)
                XCTAssertEqual(result.quality, canonical.quality, alias)
                XCTAssertEqual(result.rules, canonical.rules, alias)
            }
        }
        for (alias, id) in [("Samarthya", "Samarthata"), ("Manmath", "Manmatha")] {
            let result = try SahamaManifestationEngine.evaluate(sahamID: alias, longitude: 35,
                context: chart, natalContext: chart, natalLongitude: 35)
            let canonical = try SahamaManifestationEngine.evaluate(sahamID: id, longitude: 35,
                context: chart, natalContext: chart, natalLongitude: 35)
            XCTAssertEqual(result, canonical, alias)
        }
    }
}
