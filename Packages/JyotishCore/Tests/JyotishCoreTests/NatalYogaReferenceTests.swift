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

    func testAllFamiliesAgainstSourceOrRecordedExclusion() throws {
        let source = try fixture()
        XCTAssertFalse(source.vendorReference)
        XCTAssertEqual(source.registeredFamilyIDs.count, 68)
        XCTAssertGreaterThan(source.cases.count, 500)
        XCTAssertEqual(Set(NatalYoga.sources.keys).union(NatalYoga.unconfirmed), Set(source.registeredFamilyIDs))
        XCTAssertTrue(NatalYoga.unconfirmed.isDisjoint(with: NatalYoga.sources.keys))
        for sample in source.cases {
            let positions = Dictionary(uniqueKeysWithValues: sample.positions.map {
                ($0.name, PlanetPosition(name: $0.name, longitude: $0.longitude, speed: $0.speed))
            })
            let chart = Chart(julianDay: 2451545, ascendantLongitude: sample.ascendantLongitude, positions: positions)
            let actual = Set(try NatalYoga.calculate(chart: chart).map {
                Formation(familyID: $0.familyID, planets: Set($0.planets).sorted(), reference: $0.reference)
            })
            // BPHS 35–36 supersedes the original Python flag for these families.
            let revised = NatalNabhasa.sankhyaIDs.union(["gajakesari", "sarpa_yoga", "mala_yoga"])
            let changed: Set<String> = ["amala_from_moon","adhi_yoga","kemadruma","kalanidhi_yoga","chamara_yoga","lagnadhi_yoga","vasumati_yoga","raja_yoga_sweep","dharma_karmadhipati_yoga"]
            XCTAssertTrue(actual.allSatisfy { NatalYoga.sources[$0.familyID] != nil })
            var expected = Set(sample.active.filter { !revised.contains($0.familyID) && !changed.contains($0.familyID) && NatalYoga.sources[$0.familyID] != nil })
            func house(_ p: String, _ origin: Int) -> Int { (positions[p]!.signIndex - origin + 12) % 12 + 1 }
            let moon = positions["Mjesec"]!, sun = positions["Sunce"]!
            let pool = ["Mars","Merkur","Jupiter","Venera","Saturn"]
            let isolated = pool.allSatisfy { ![1,2,12].contains(house($0,moon.signIndex)) && ![1,4,7,10].contains(house($0,chart.ascendantSign)) }
            func has(_ id: String) -> Bool { actual.contains { $0.familyID == id } }
            XCTAssertEqual(has("kemadruma"), isolated)
            let waxing = Astro.normalize(moon.longitude - sun.longitude) < 180
            let mercury = try !ShadbalaTimeStrength.isMercuryMalefic(positions: positions)
            let benefics = ["Venera","Jupiter"] + (mercury ? ["Merkur"] : []) + (waxing ? ["Mjesec"] : [])
            XCTAssertEqual(has("adhi_yoga"), Set(benefics.map { house($0,moon.signIndex) }).isSuperset(of: [6,7,8]))
            XCTAssertEqual(has("vasumati_yoga"), mercury && ["Jupiter","Merkur","Venera"].allSatisfy { [3,6,10,11].contains(house($0,moon.signIndex)) })
            let jSign = positions["Jupiter"]!.signIndex
            XCTAssertEqual(has("kalanidhi_yoga"), [2,5].contains(house("Jupiter",chart.ascendantSign)) && house("Venera",jSign) == 7 && house("Merkur",jSign) == 7)
            let amala = [chart.ascendantSign,moon.signIndex].contains { pivot in
                let ten = PlanetaryStrength.planets.filter { house($0,pivot) == 10 }
                return ten.count == 1 && benefics.contains(ten[0])
            }
            XCTAssertEqual(has("amala_from_moon"), amala)

            let seven = PlanetaryStrength.planets
            let angles = seven.filter { (positions[$0]!.signIndex - chart.ascendantSign) % 3 == 0 }
            let occupied = Set(angles.map { positions[$0]!.signIndex })
            if occupied.count >= 3 {
                let malefics = Set(["Sunce","Mars","Saturn"])
                if Set(angles).isSubset(of: malefics) || Set(angles).isDisjoint(with: malefics) {
                    expected.insert(Formation(familyID: malefics.contains(angles[0]) ? "sarpa_yoga" : "mala_yoga", planets: angles.sorted(), reference: "Lagna"))
                }
            }
            let nabhasa = Set(NatalNabhasa.evaluate(positions: positions, ascendantSign: chart.ascendantSign).map(\.id))
            if nabhasa.subtracting(NatalNabhasa.sankhyaIDs).isEmpty {
                expected.formUnion(sample.active.filter { NatalNabhasa.sankhyaIDs.contains($0.familyID) })
            }
            let j = positions["Jupiter"]!
            let angular = (j.signIndex - chart.ascendantSign) % 3 == 0
            let moonAngular = (j.signIndex - positions["Mjesec"]!.signIndex) % 3 == 0
            let support = benefics.filter { $0 != "Jupiter" }.contains { (j.signIndex - positions[$0]!.signIndex) % 6 == 0 }
            if (angular || moonAngular) && support && ![1,2,5,6,9].contains(j.signIndex)
                && abs(Astro.signedDifference(j.longitude - positions["Sunce"]!.longitude)) > 11 {
                expected.insert(Formation(familyID: "gajakesari", planets: ["Jupiter","Mjesec"], reference: angular ? "Lagna" : "Chandra Lagna"))
            }
            let unchanged = actual.filter { !changed.contains($0.familyID) }
            let missing = expected.subtracting(actual).map { "\($0.familyID):\($0.planets):\($0.reference)" }.sorted()
            let unexpected = unchanged.subtracting(expected).map { "\($0.familyID):\($0.planets):\($0.reference)" }.sorted()
            XCTAssertEqual(unchanged, expected, "\(sample.id) missing=\(missing) unexpected=\(unexpected)")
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
