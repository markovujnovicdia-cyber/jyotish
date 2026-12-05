import Foundation
import XCTest
@testable import JyotishCore

final class SahamaAspectTests: XCTestCase {
    func testTukaNumericalValuesMatchPrintedCoefficientsAndAreDirected() throws {
        // Hāyanaratna2.3 pp177–179, Tājikamuktāvali40–41, including its
        // explicitly separate Samarasiṃha sextile adjustment. These are
        // transcribed constants/coefficient examples, not generated fixtures.
        let samples: [(Double, Double)] = [
            (0,60), (15,30), (30,0), (45,0), (60,40), (75,20),
            (90,30), (105,15), (120,45), (135,22.5), (150,0),
            (165,0), (180,60), (195,30), (210,0), (225,0),
            (240,45), (255,22.5), (270,30), (285,15),
            (300,10), (315,5), (330,0), (345,0), (360,60)
        ]
        for (distance, expected) in samples {
            XCTAssertEqual(try SahamaAspectEngine.numericalStrength(distance: distance),
                           expected, accuracy: 1e-10, "distance \(distance)")
        }
        XCTAssertNotEqual(try SahamaAspectEngine.numericalStrength(distance: 60),
                          try SahamaAspectEngine.numericalStrength(distance: 300))
        // Hāyanaratna177's Moon5Aries/Mars15Virgo example gets20 only in
        // Balabhadra's separately described continuous/easy scheme. The
        // selected Tuka sign-restricted method correctly gives zero here.
        XCTAssertEqual(try SahamaAspectEngine.numericalStrength(distance: 160), 0)
    }

    func testNormalizationAtAriesAndInvalidNumbers() throws {
        XCTAssertEqual(try SahamaAspectEngine.numericalStrength(distance: -60), 10)
        XCTAssertEqual(try SahamaAspectEngine.numericalStrength(distance: 720), 60)
        XCTAssertThrowsError(try SahamaAspectEngine.numericalStrength(distance: .infinity))
        XCTAssertThrowsError(try SahamaAspectEngine.analyze(
            planet: PlanetPosition(name: "Mars", longitude: 0, speed: .nan),
            targetLongitude: 1, positions: [:]))
    }

    func testRealSignedMotionAtFixedPointIncludingRetrogradeAndStation() throws {
        func relation(_ longitude: Double, _ speed: Double) throws -> SahamaPlanetAspect {
            try SahamaAspectEngine.analyze(
                planet: PlanetPosition(name: "Mars", longitude: longitude, speed: speed),
                targetLongitude: 70, positions: [:])
        }
        XCTAssertEqual(try relation(0, 0.6).motion, .applying)
        XCTAssertEqual(try relation(0, -0.6).motion, .separating)
        XCTAssertEqual(try relation(20, 0.6).motion, .separating)
        XCTAssertEqual(try relation(20, -0.6).motion, .applying)
        XCTAssertEqual(try relation(0, 0).motion, .stationary)
        XCTAssertEqual(try relation(10, -0.6).motion, .exact)
        XCTAssertEqual(try relation(10, 0).motion, .exact)
        XCTAssertEqual(try relation(0, 1e-14).motion, .applying,
                       "No invented astrological speed threshold may turn a nonzero speed stationary")
    }

    func testOwnPlanetOrbHasNoInventedSahamaOrb() throws {
        for (planet, orb) in SahamaAspectEngine.orbs {
            let source = PlanetPosition(name: planet, longitude: 0, speed: 1)
            let boundary = try SahamaAspectEngine.analyze(planet: source,
                targetLongitude: 60 + orb, positions: [:])
            let outside = try SahamaAspectEngine.analyze(planet: source,
                targetLongitude: 60 + orb + 0.001, positions: [:])
            XCTAssertEqual(boundary.ownOrb, orb)
            XCTAssertTrue(boundary.withinSignOrb)
            XCTAssertFalse(outside.withinSignOrb)
        }
    }

    func testSignBoundaryDoesNotBorrowOrbFromDifferentPhysicalAspect() throws {
        // Aries29 -> Cancer0 is a sign-square, but physically one degree from
        // a sextile. The sextile's small residual cannot activate the square.
        let row = try SahamaAspectEngine.analyze(
            planet: PlanetPosition(name: "Merkur", longitude: 29, speed: 1),
            targetLongitude: 90, positions: [:])
        XCTAssertEqual(row.kind, .sextile)
        XCTAssertEqual(row.signAspectKind, .square)
        XCTAssertEqual(row.offset, 1, accuracy: 1e-10)
        XCTAssertEqual(try XCTUnwrap(row.signOffset), 29, accuracy: 1e-10)
        XCTAssertTrue(row.withinOwnOrb)
        XCTAssertFalse(row.withinSignOrb)
        XCTAssertFalse(row.effectiveSignContact)
    }

    func testFriendlyMaleficAndHostileBeneficModifyEffectNotGeometry() throws {
        let mars = try SahamaAspectEngine.analyze(
            planet: PlanetPosition(name: "Mars", longitude: 0, speed: 1),
            targetLongitude: 60, positions: [:])
        XCTAssertEqual(mars.planetNature, .malefic)
        XCTAssertEqual(mars.aspectNature, .friendly)
        XCTAssertEqual(mars.effect, .adverse)
        XCTAssertEqual(mars.effectFraction, 0.5)
        XCTAssertEqual(mars.strength, 40)
        let venus = try SahamaAspectEngine.analyze(
            planet: PlanetPosition(name: "Venera", longitude: 0, speed: 1),
            targetLongitude: 90, positions: [:])
        XCTAssertEqual(venus.planetNature, .benefic)
        XCTAssertEqual(venus.aspectNature, .hostile)
        XCTAssertEqual(venus.effect, .supportive)
        XCTAssertEqual(venus.effectFraction, 0.5)
        XCTAssertEqual(venus.strength, 30)
        let conjunction = try SahamaAspectEngine.analyze(
            planet: PlanetPosition(name: "Venera", longitude: 0, speed: 1),
            targetLongitude: 5, positions: [:])
        XCTAssertEqual(conjunction.effect, .contextDependent)
        XCTAssertNil(conjunction.effectFraction)
    }

    func testContextualPlanetNatureAndLordRelationship() throws {
        var points = [
            "Sunce": PlanetPosition(name: "Sunce", longitude: 100, speed: 1),
            "Mjesec": PlanetPosition(name: "Mjesec", longitude: 200, speed: 13),
            "Merkur": PlanetPosition(name: "Merkur", longitude: 110, speed: 1),
            "Jupiter": PlanetPosition(name: "Jupiter", longitude: 200, speed: 0.1)
        ]
        XCTAssertEqual(SahamaAspectEngine.nature(of: "Mjesec", positions: points), .benefic)
        XCTAssertEqual(SahamaAspectEngine.nature(of: "Merkur", positions: points), .malefic)
        points["Sunce"] = PlanetPosition(name: "Sunce", longitude: 150, speed: 1)
        XCTAssertEqual(SahamaAspectEngine.nature(of: "Merkur", positions: points), .benefic)
        points["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 100, speed: 13)
        XCTAssertEqual(SahamaAspectEngine.nature(of: "Mjesec", positions: points), .malefic)
        XCTAssertEqual(SahamaAspectEngine.relationship(planet: "Merkur", lord: "Jupiter", positions: points), .hostile)
        XCTAssertEqual(SahamaAspectEngine.relationship(planet: "Jupiter", lord: "Jupiter", positions: points), .same)
        XCTAssertEqual(SahamaAspectEngine.relationship(planet: "Merkur", lord: nil, positions: points), .unknown)
    }

    func testHandConventionProvenanceAndCodableRoundTrip() throws {
        let planet = PlanetPosition(name: "Mars", longitude: 0, speed: -0.1)
        let dexter = try SahamaAspectEngine.analyze(planet: planet, targetLongitude: 60, positions: [:])
        let sinister = try SahamaAspectEngine.analyze(planet: planet, targetLongitude: 300, positions: [:])
        let opposition = try SahamaAspectEngine.analyze(planet: planet, targetLongitude: 180, positions: [:])
        XCTAssertEqual(dexter.hand, .dexterBalabhadra)
        XCTAssertEqual(sinister.hand, .sinisterBalabhadra)
        XCTAssertEqual(opposition.hand, .undirected)
        XCTAssertTrue(dexter.sources.contains { $0.passage == "Tājikamuktāvali40–41" })
        XCTAssertTrue(dexter.sources.contains { $0.id == "sahama-fixed-point-motion" })
        let data = try JSONEncoder().encode(dexter)
        XCTAssertEqual(try JSONDecoder().decode(SahamaPlanetAspect.self, from: data), dexter)
    }
}
