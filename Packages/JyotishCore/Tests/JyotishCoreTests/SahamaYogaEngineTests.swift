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
        XCTAssertEqual(unresolved.found, false)
        XCTAssertEqual(unresolved.verification, .verified)
    }

    func testRaddaDirectionsAtExactContact() throws {
        // HR 3.11 p.337. All three examples have Aries rising and degree ten.
        for (mars, jupiter, reason) in [(160.0,160.0,"6. kući"),(340,280,"Odgoda"),(100,340,"Brži u kutnoj")] {
            let c = context(["Mars":(mars,0.6),"Jupiter":(jupiter,0.08),"Sunce":(160,1),"Saturn":(160,0.03)],ascendant:0)
            let result = try row("Radda",lord:"Mars",other:"Jupiter",context:c)
            XCTAssertTrue(result.isConfirmedActive)
            XCTAssertTrue(result.note?.contains(reason) == true)
        }
    }

    func testAllSixteenRemainVisibleAndUnverifiedConditionsStayUnknown() {
        let rows = SahamaYogaEngine.evaluate(context: context(), sahamaLord: "Merkur")
        XCTAssertEqual(Set(rows.map(\.name)), Set(SahamaYogaEngine.names))
        XCTAssertEqual(Set(rows.map(\.id)).count, rows.count)
        XCTAssertTrue(rows.filter { $0.verification == .unverified }.allSatisfy { $0.found == nil })
        let missing = SahamaChartContext(chart: Chart(julianDay: 2451545, ascendantLongitude: 0, positions: [:]), isDay: true)
        let unavailable = SahamaYogaEngine.evaluate(context: missing, sahamaLord: "Mars")
        XCTAssertEqual(unavailable.count, 16)
        XCTAssertTrue(unavailable.allSatisfy { $0.found == nil })
    }

    func testDignityOfSlowerMarsAndUndignifiedMoon() throws {
        for (mars,expected) in [(12.0,true),(72.0,false)] {
            let c = context(["Mars":(mars,0.5),"Mjesec":(310,13)],ascendant:0)
            XCTAssertEqual(try row("Duparikutha", lord:"Mjesec", other:"Mars", context:c).found,expected)
        }
    }

    func testKhallasaraUsesBalabhadrasPriorApplication() throws {
        for (moon, active) in [(179.5,true),(15.0,false)] {
            let c = context(["Sunce":(8,1),"Mars":(312,0.6),"Mjesec":(moon,13)])
            XCTAssertEqual(try row("Khallasara",lord:"Sunce",other:"Mars",context:c).isConfirmedActive,active)
        }
    }

    func testLunarIngressReceiverAndMissingEphemeris() throws {
        var c = context(["Sunce":(8,1),"Mars":(312,0.6),"Mjesec":(179.5,13),"Saturn":(186,0.03),
                         "Venera":(135,1.2)],ascendant:120)
        XCTAssertNil(try row("Gairi-Kambula",lord:"Sunce",other:"Mars",context:c).found)
        var points = c.chart.positions
        points["Mjesec"] = PlanetPosition(name:"Mjesec",longitude:180,speed:13)
        c.lunarIngress = points
        XCTAssertEqual(try row("Gairi-Kambula",lord:"Sunce",other:"Mars",context:c).helpers,["Saturn"])
        points["Saturn"] = PlanetPosition(name:"Saturn",longitude:199,speed:0.03)
        c.lunarIngress = points
        XCTAssertEqual(try row("Gairi-Kambula",lord:"Sunce",other:"Mars",context:c).found,false)
    }

    func testRealIngressIncludingPiscesWrap() throws {
        for day in stride(from: 0, to: 29, by: 2) {
            let jd = 2451545 + Double(day)
            let chart = Chart(julianDay:jd,ascendantLongitude:0,positions:try Ephemeris.positions(julianDay:jd))
            let moon = try XCTUnwrap(Ephemeris.nextLunarIngress(chart:chart)["Mjesec"])
            XCTAssertEqual(moon.signIndex, (chart.positions["Mjesec"]!.signIndex + 1) % 12)
            XCTAssertLessThan(moon.degree,1e-6)
        }
    }

    func testTambiraRequiresActualClosingSpeedAcrossSigns() throws {
        for (speed,expected) in [(0.01,true),(0.08,false)] {
            let c = context(["Saturn":(329,0.03),"Jupiter":(335,speed),"Venera":(92,1.1)],ascendant:180)
            XCTAssertEqual(try row("Tambira",lord:"Venera",other:"Saturn",context:c).found,expected)
        }
    }

    func testDuruphaReportsActualCauseAndKeepsMissingVisibilityUnknown() throws {
        for moon in [194.99,195,224.99,225] {
            let c = context(["Mjesec":(moon,13)])
            let d = try XCTUnwrap(SahamaYogaEngine.evaluate(context:c,sahamaLord:"Mjesec").first { $0.name == "Durupha" })
            XCTAssertEqual(d.note?.contains("polovica Vage"), moon >= 195 && moon < 225)
            XCTAssertFalse(d.note?.contains("Retrogradnost") == true)
        }
        let c = context(["Jupiter":(95,0.1),"Sunce":(62,1),"Mjesec":(108,13),"Venera":(99,1),
                         "Mars":(64,0.6),"Saturn":(60,0.03)],ascendant:95)
        let rows = SahamaYogaEngine.evaluate(context:c,sahamaLord:"Jupiter")
        XCTAssertNil(try XCTUnwrap(rows.first { $0.name == "Durupha" }).found)
        XCTAssertNil(try XCTUnwrap(rows.first { $0.name == "Kutta" }).found)
    }

    func testKuttaRequiresVisibilityAndExcludesMaleficAspect() throws {
        for visible in [true,false] {
            for mars in [64.0,95] {
                let c = context(["Jupiter":(95,0.1),"Sunce":(62,1),"Mjesec":(108,13),"Venera":(99,1),
                                 "Mars":(mars,0.6),"Saturn":(60,0.03)],ascendant:95)
                let chart = SahamaChartContext(chart:c.chart,isDay:true,heliacalVisibility:["Jupiter":visible])
                let rows = SahamaYogaEngine.evaluate(context:chart,sahamaLord:"Jupiter")
                XCTAssertEqual(rows.first { $0.name == "Kutta" }?.found,visible && mars == 64)
            }
        }
    }
}
