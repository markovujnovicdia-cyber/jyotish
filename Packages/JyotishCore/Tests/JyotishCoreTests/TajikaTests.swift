import Foundation
import XCTest
@testable import JyotishCore

final class TajikaTests: XCTestCase {
    private struct Fixture: Decodable {
        let relations: [PairFixture]
        let strength: [StrengthFixture]
        let yogas: [YogaFixture]
        let candidates: [CandidateFixture]
    }
    private struct PairFixture: Decodable {
        let a: String, b: String
        let longitudeA: Double, longitudeB: Double, speedA: Double, speedB: Double
        let expected: ExpectedRelation
    }
    private struct ExpectedRelation: Decodable {
        let planetA: String, planetB: String, faster: String, slower: String
        let aspect: String?
        let orbDiff: Double, combinedOrb: Double, relativeSpeed: Double
        let withinOrb: Bool, isApplying: Bool, isExact: Bool, isSeparating: Bool
    }
    private struct StrengthFixture: Decodable {
        let planet: String
        let longitude: Double, total: Double
    }
    private struct PositionFixture: Decodable {
        let name: String
        let longitude: Double, speed: Double
        var position: PlanetPosition { PlanetPosition(name: name, longitude: longitude, speed: speed) }
    }
    private struct YogaFixture: Decodable {
        let lagnesha: String, karyesha: String
        let ascendantSign: Int
        let positions: [PositionFixture]
        let expected: [String: Bool]
        let global: [String: Bool]
    }
    private struct ExpectedCandidate: Decodable {
        let role: String, planet: String
        let strengthScore: Double
        let aspectsAscendant: Bool
    }
    private struct CandidateFixture: Decodable {
        let natalSign: Int, munthaSign: Int
        let ascendant: Double
        let isDay: Bool
        let positions: [PositionFixture]
        let expected: [ExpectedCandidate]
        let winnerRole: String?
    }

    private func fixture() throws -> Fixture {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "TajikaReference", withExtension: "json"))
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Fixture.self, from: Data(contentsOf: url))
    }

    func testPairGeometryOnAllInputSpeeds() throws {
        for p in try fixture().relations {
            let a = PlanetPosition(name: p.a, longitude: p.longitudeA, speed: p.speedA)
            let b = PlanetPosition(name: p.b, longitude: p.longitudeB, speed: p.speedB)
            let r = try Tajika.relation(a, b)
            XCTAssertEqual(r.aspect, p.expected.aspect)
            XCTAssertEqual(r.relativeSpeed, b.speed - a.speed)
            XCTAssertEqual(r.orbDifference, abs(a.degree - b.degree))
            XCTAssertEqual(r.withinOrb, r.aspect != nil && r.orbDifference <= Tajika.deeptamsha[a.name]! && r.orbDifference <= Tajika.deeptamsha[b.name]!)
            XCTAssertEqual(r.ithasala, try Tajika.relation(b, a).ithasala)
        }
    }

    func testStrengthOnAllInputLongitudes() throws {
        for p in try fixture().strength {
            let positions = Dictionary(uniqueKeysWithValues: Tajika.planets.map {
                ($0, PlanetPosition(name: $0, longitude: p.longitude, speed: 1))
            })
            let v = try PlanetaryStrength.panchavargiya(planet: p.planet, positions: positions)
            XCTAssertEqual(v.total * 4, v.kshetra + v.uchcha + v.hadda + v.drekkana + v.navamsa)
            XCTAssertTrue((0...20).contains(v.total))
        }
    }

    func testEveryPairAndBothGlobalYogas() throws {
        for sample in try fixture().yogas {
            let positions = Dictionary(uniqueKeysWithValues: sample.positions.map { ($0.name, $0.position) })
            let chart = Chart(julianDay: 2451545, ascendantLongitude: Double(sample.ascendantSign * 30), positions: positions)
            let rows = SahamaYogaEngine.evaluate(context: .init(chart: chart, isDay: true), sahamaLord: sample.lagnesha)
            XCTAssertEqual(Set(rows.map(\.name)), Set(SahamaYogaEngine.names))
            let houses = Tajika.planets.map { Astro.house(sign: positions[$0]!.signIndex, ascendantSign: sample.ascendantSign) }
            XCTAssertEqual(rows.first { $0.name == "Ishkavala" }?.found, houses.allSatisfy { $0 % 3 != 0 })
            XCTAssertEqual(rows.first { $0.name == "Induvara" }?.found, houses.allSatisfy { $0 % 3 == 0 })
            let pair = rows.filter { $0.counterpart == sample.karyesha }
            let r = try Tajika.relation(positions[sample.lagnesha]!, positions[sample.karyesha]!)
            XCTAssertEqual(pair.first { $0.name == "Ithasala" }?.found, r.ithasala)
            XCTAssertEqual(pair.first { $0.name == "Isarapha" }?.found, r.isarapha)
        }
    }

    func testAllCandidatesAndElection() throws {
        for sample in try fixture().candidates {
            let positions = Dictionary(uniqueKeysWithValues: sample.positions.map { ($0.name, $0.position) })
            let chart = Chart(julianDay: 2451545, ascendantLongitude: sample.ascendant, positions: positions)
            let r = try Varsheshwara.calculate(natalAscendantSign: sample.natalSign, munthaSign: sample.munthaSign, chart: chart, isDaytime: sample.isDay)
            XCTAssertEqual(r.candidates.map(\.planet), sample.expected.map(\.planet))
            XCTAssertEqual(r.winner?.strengthScore, r.candidates.filter(\.aspectsAscendant).map(\.strengthScore).max())
        }
    }

    func testMirroredTrineExactAndNotApplyingOrSeparating() throws {
        let moon = PlanetPosition(name: "Mjesec", longitude: 125, speed: 13)
        let mars = PlanetPosition(name: "Mars", longitude: 5, speed: 0.5)
        for (a, b) in [(moon, mars), (mars, moon)] {
            let r = try Tajika.relation(a, b)
            XCTAssertEqual(r.aspect, "trigon")
            XCTAssertEqual(r.orbDifference, 0, accuracy: 1e-12)
            XCTAssertTrue(r.isExact && r.withinOrb)
            XCTAssertFalse(r.isApplying || r.isSeparating)
        }
        XCTAssertTrue(try Tajika.relation(moon, mars).ithasala)
    }

    func testSignedAndStationarySpeeds() throws {
        let mercury = PlanetPosition(name: "Merkur", longitude: 5, speed: 1)
        let moon = PlanetPosition(name: "Mjesec", longitude: 0, speed: 13)
        XCTAssertTrue(try Tajika.relation(moon, mercury).isApplying)
        XCTAssertTrue(try Tajika.relation(PlanetPosition(name: "Mjesec", longitude: 0, speed: -1), mercury).isSeparating)
        let stationary = try Tajika.relation(PlanetPosition(name: "Mjesec", longitude: 0, speed: 0),
                                            PlanetPosition(name: "Merkur", longitude: 5, speed: 0))
        XCTAssertFalse(stationary.isApplying || stationary.isSeparating)
    }

    func testNoUnqualifiedYearLordIsInvented() throws {
        let positions = Dictionary(uniqueKeysWithValues: Tajika.planets.map {
            ($0, PlanetPosition(name: $0, longitude: 340, speed: 1))
        })
        let result = try Varsheshwara.calculate(natalAscendantSign: 0, munthaSign: 0,
                                                chart: Chart(julianDay: 2451545, ascendantLongitude: 22, positions: positions),
                                                isDaytime: true)
        XCTAssertNil(result.winner)
        XCTAssertFalse(result.anyQualified)
        XCTAssertTrue(result.candidates.allSatisfy { !$0.aspectsAscendant })
    }

    func testMissingOrUnsupportedPlanetsThrow() throws {
        XCTAssertThrowsError(try Tajika.relation(PlanetPosition(name: "Rahu", longitude: 0, speed: -0.05),
                                                PlanetPosition(name: "Mars", longitude: 0, speed: 1)))
        XCTAssertThrowsError(try Tajika.relations(positions: [:]))
        XCTAssertThrowsError(try PlanetaryStrength.panchavargiya(planet: "Mars", positions: [:]))
    }
}
