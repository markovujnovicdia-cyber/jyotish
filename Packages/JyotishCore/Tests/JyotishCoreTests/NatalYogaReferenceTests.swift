import Foundation
import XCTest
@testable import JyotishCore

/// Migration parity with the repository's original engine, not PL9 output.
/// Compare active formations and their participating planets; score labels and
/// prose are intentionally absent from the compact native report.
final class NatalYogaReferenceTests: XCTestCase {
    private struct Fixture: Decodable {
        let vendorReference: Bool
        let registeredFamilyIDs: [String]
        let positiveCaseCountByFamily: [String: Int]
        let cases: [Case]
    }
    private struct Case: Decodable {
        let id: String
        let ascendantLongitude: Double
        let positions: [Point]
        let active: [Formation]
    }
    private struct Point: Decodable {
        let name: String
        let longitude: Double
        let speed: Double
    }
    private struct Formation: Decodable, Hashable {
        let familyID: String
        let planets: [String]
        let reference: String
    }

    private func fixture() throws -> Fixture {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "NatalYogaPythonReference", withExtension: "json"))
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    func testActiveFormationsMatchOriginalEngineAcrossSyntheticCharts() throws {
        let source = try fixture()
        XCTAssertFalse(source.vendorReference)
        XCTAssertEqual(source.registeredFamilyIDs.count, 68)
        XCTAssertGreaterThan(source.cases.count, 500)
        for sample in source.cases {
            let positions = Dictionary(uniqueKeysWithValues: sample.positions.map {
                ($0.name, PlanetPosition(name: $0.name, longitude: $0.longitude, speed: $0.speed))
            })
            let chart = Chart(julianDay: 2451545, ascendantLongitude: sample.ascendantLongitude, positions: positions)
            let actual = Set(try NatalYoga.calculate(chart: chart).map {
                Formation(familyID: $0.familyID, planets: Set($0.planets).sorted(), reference: $0.reference)
            })
            let expected = Set(sample.active)
            let missing = expected.subtracting(actual).map { "\($0.familyID):\($0.planets):\($0.reference)" }.sorted()
            let unexpected = actual.subtracting(expected).map { "\($0.familyID):\($0.planets):\($0.reference)" }.sorted()
            XCTAssertEqual(actual, expected, "\(sample.id) missing=\(missing) unexpected=\(unexpected)")
        }
    }

    func testReferenceExercisesPositiveFormationsAcrossCatalogue() throws {
        let source = try fixture()
        XCTAssertEqual(Set(source.positiveCaseCountByFamily.keys), Set(source.registeredFamilyIDs))
        // The original Sarpa rule requires three malefics to occupy all four
        // angles, so it has no positive case under the fixed default nature.
        // Preserve this explicit limit instead of treating coverage as proof
        // of every classical interpretation.
        let uncovered = source.positiveCaseCountByFamily.filter { $0.value == 0 }.map(\.key).sorted()
        XCTAssertEqual(uncovered, ["sarpa_yoga"])
        for (family, positiveCount) in source.positiveCaseCountByFamily where family != "sarpa_yoga" {
            XCTAssertGreaterThan(positiveCount, 0, family)
        }
        // Broad relationship sweeps occur in every chart in this synthetic
        // sample; do not pretend the fixture proves an absent branch for them.
        // Every formation still receives the full participant parity check.
        let alwaysPresent = source.positiveCaseCountByFamily.filter {
            $0.value == source.cases.count
        }.map(\.key).sorted()
        XCTAssertEqual(alwaysPresent, ["atmakaraka_raja_yoga", "dhana_yoga_lords", "raja_yoga_sweep"])
    }
}
