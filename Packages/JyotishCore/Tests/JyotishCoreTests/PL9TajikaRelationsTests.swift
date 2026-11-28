import XCTest
@testable import JyotishCore

final class PL9TajikaRelationsTests: XCTestCase {
    private func point(_ name: String, _ degree: Double, speed: Double = 1) -> PlanetPosition {
        PlanetPosition(name: name, longitude: 240 + degree, speed: speed)
    }
    private func relation(_ a: PlanetPosition, _ b: PlanetPosition) throws -> TajikaRelation {
        try Tajika.analyze(a, b, aspectConvention: .parasharaLight)
    }

    func testMeanOrbAndFixedRankDoNotDependOnActualSpeedMagnitude() throws {
        // Mercury remains the faster-ranked body even at this physical speed.
        // A 10° gap fits its 11° mean orb with Sun, beyond Mercury's own 7°.
        let mercury = point("Merkur", 0, speed: 0.1), sun = point("Sunce", 10)
        let actual = try relation(mercury, sun)
        XCTAssertEqual(actual.faster, "Merkur")
        XCTAssertEqual(actual.combinedOrb, 11)
        XCTAssertTrue(actual.withinOrb && actual.isApplying)
        let reversed = try relation(sun, mercury)
        XCTAssertEqual(reversed.faster, actual.faster)
        XCTAssertEqual(reversed.isApplying, actual.isApplying)
        XCTAssertEqual(reversed.orbDifference, actual.orbDifference)
        let boundary = try relation(mercury, point("Sunce", 11))
        XCTAssertFalse(boundary.withinOrb)
        XCTAssertFalse(boundary.isApplying)
    }

    func testCompleteIthasalaAndEsharphaHaveDistinctOneDegreeBoundaries() throws {
        let sun = point("Sunce", 10)
        let complete = try relation(point("Merkur", 10.5, speed: -1), sun)
        XCTAssertTrue(complete.isApplying && complete.isExact)
        XCTAssertFalse(complete.isSeparating)
        let boundary = try relation(point("Merkur", 11), sun)
        XCTAssertFalse(boundary.isApplying || boundary.isExact || boundary.isSeparating)
        let separating = try relation(point("Merkur", 11.00001), sun)
        XCTAssertTrue(separating.isSeparating)
        XCTAssertFalse(separating.isApplying || separating.isExact)
    }

    func testCrossSignIthasalaIsNotAnOrdinaryDerivedYoga() throws {
        var positions = Dictionary(uniqueKeysWithValues: Tajika.planets.map {
            ($0, point($0, 20))
        })
        positions["Merkur"] = PlanetPosition(name: "Merkur", longitude: 29.5, speed: 1)
        positions["Mars"] = PlanetPosition(name: "Mars", longitude: 30.2, speed: 0.5)
        let cross = try relation(positions["Merkur"]!, positions["Mars"]!)
        XCTAssertTrue(cross.isApplying && cross.withinOrb)
        XCTAssertEqual(cross.orbDifference, 0.7, accuracy: 1e-12)
        XCTAssertEqual(cross.aspect, "prijelaz znaka")
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: 0,
                                          aspectConvention: .parasharaLight)
        for name in ["Manau", "Kambula", "Radda", "Duparikutha"] {
            XCTAssertFalse(report.first { $0.name == name }?.formations.contains {
                Set($0.pair) == ["Merkur", "Mars"]
            } ?? false, name)
        }
    }

    func testJupiterSeparatingGeometryAndPrintedReportOmissionStayDistinct() throws {
        var positions = Dictionary(uniqueKeysWithValues: Tajika.planets.map { ($0, point($0, 20)) })
        positions["Jupiter"] = point("Jupiter", 11, speed: 0.1)
        positions["Saturn"] = point("Saturn", 5, speed: 0.03)
        XCTAssertTrue(try relation(positions["Jupiter"]!, positions["Saturn"]!).isSeparating)
        let listed = try Tajika.isarapha(positions: positions, aspectConvention: .parasharaLight)
        XCTAssertFalse(listed.contains { Set([$0.planetA, $0.planetB]) == ["Jupiter", "Saturn"] })
    }

    func testNewReportRejectsInvalidAndIncompleteCoordinates() throws {
        let sun = point("Sunce", 10)
        XCTAssertThrowsError(try relation(sun, sun))
        XCTAssertThrowsError(try relation(PlanetPosition(name: "Rahu", longitude: 1, speed: 1), sun))
        XCTAssertThrowsError(try relation(PlanetPosition(name: "Merkur", longitude: .nan, speed: 1), sun))
        XCTAssertThrowsError(try relation(PlanetPosition(name: "Merkur", longitude: 1, speed: .infinity), sun))
        XCTAssertThrowsError(try Tajika.activeYogas(positions: ["Sunce": sun], ascendantSign: 0,
                                                   aspectConvention: .parasharaLight))
        let positions = Dictionary(uniqueKeysWithValues: Tajika.planets.map { ($0, point($0, 20)) })
        XCTAssertThrowsError(try Tajika.karyeshaYogas(lagnesha: "Merkur", karyesha: "Sunce",
                                                     positions: positions, ascendantSign: 0,
                                                     aspectConvention: .parasharaLight))
        XCTAssertThrowsError(try Tajika.globalYogas(positions: positions, ascendantSign: 0,
                                                   aspectConvention: .parasharaLight))
    }
}
