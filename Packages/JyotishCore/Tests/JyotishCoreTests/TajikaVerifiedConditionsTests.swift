import Foundation
import XCTest
@testable import JyotishCore

final class TajikaVerifiedConditionsTests: XCTestCase {
    private struct Published: Decodable {
        let familyOrder: [Family]
        let sourcePlanetNames: [String: String]
        let cases: [Reference]
    }
    private struct Family: Decodable { let name: String }
    private struct Reference: Decodable {
        let id: String, sourceClock: String
        let ascendantLongitude: Double
        let planets: [Position]
        let reportedPresence: [Bool]
        let reportedPairStrings: [String]
    }
    private struct Position: Decodable { let name: String; let longitude: Double, speed: Double }
    private struct Primary: Decodable { let reportedYogas: [ExpectedYoga] }
    private struct ExpectedYoga: Decodable {
        let name: String
        let active: Bool
        let pairs: [[String]]
    }
    private struct Uploaded: Decodable { let annual: Annual }
    private struct Annual: Decodable { let positions: [PrintedPosition] }
    private struct PrintedPosition: Decodable {
        let name: String
        let longitude: Double
        let speed: Double?
    }

    private func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }
    private func pair(_ names: [String]) -> String { names.sorted().joined(separator: "/") }
    private func actualPairs(_ group: TajikaYogaGroup?) -> Set<String> {
        Set(group?.formations.filter { !$0.pair.isEmpty }.map { pair($0.pair) } ?? [])
    }

    func testRaddaAndDuparikuthaAgainstTwelveIndependentAnnualReports() throws {
        let source = try load("PL9TajikaPublished", as: Published.self)
        XCTAssertEqual(source.cases.count, 12)
        var positiveCounts = ["Radda": 0, "Duparikutha": 0]
        for reference in source.cases {
            let positions = Dictionary(uniqueKeysWithValues: reference.planets.map {
                ($0.name, PlanetPosition(name: $0.name, longitude: $0.longitude, speed: $0.speed))
            })
            let report = try Tajika.activeYogas(positions: positions,
                                                ascendantSign: Int(reference.ascendantLongitude / 30),
                                                aspectConvention: .parasharaLight)
            for name in ["Radda", "Duparikutha"] {
                let index = try XCTUnwrap(source.familyOrder.firstIndex { $0.name == name })
                let expectedPresence = reference.reportedPresence[index]
                let raw = reference.reportedPairStrings[index]
                let expectedPairs = try Set(raw.split(separator: ",").map { sourcePair -> String in
                    let names = try sourcePair.split(separator: "-").map {
                        try XCTUnwrap(source.sourcePlanetNames[String($0)])
                    }
                    return pair(names)
                })
                let actual = report.first { $0.name == name }
                let context = "\(reference.sourceClock)/\(reference.id)/\(name)"
                XCTAssertEqual(actual != nil, expectedPresence, context)
                XCTAssertEqual(actualPairs(actual), expectedPairs, context)
                if expectedPresence { positiveCounts[name, default: 0] += 1 }
            }
        }
        XCTAssertEqual(positiveCounts["Radda"], 10)
        XCTAssertEqual(positiveCounts["Duparikutha"], 1)
    }

    func testAllEightVerifiedFamiliesAgainstTheOriginalUserPDF() throws {
        let primary = try load("PL9TajikaReport", as: Primary.self)
        let uploaded = try load("PL9UploadedReports", as: Uploaded.self)
        let lagna = try XCTUnwrap(uploaded.annual.positions.first { $0.name == "Lagna" })
        let positions = try Dictionary(uniqueKeysWithValues: uploaded.annual.positions
            .filter { Tajika.planets.contains($0.name) }.map { row in
                (row.name, PlanetPosition(name: row.name, longitude: row.longitude,
                                          speed: try XCTUnwrap(row.speed)))
            })
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: Int(lagna.longitude / 30),
                                                aspectConvention: .parasharaLight)
        let verified: Set<String> = [
            "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Manau", "Kambula", "Radda", "Duparikutha"
        ]
        XCTAssertEqual(primary.reportedYogas.count, 16)
        XCTAssertEqual(primary.reportedYogas.filter { verified.contains($0.name) }.count, 8)
        for expected in primary.reportedYogas where verified.contains(expected.name) {
            let actual = report.first { $0.name == expected.name }
            XCTAssertEqual(actual != nil, expected.active, expected.name)
            XCTAssertEqual(actualPairs(actual), Set(expected.pairs.map(pair)), expected.name)
        }
        XCTAssertEqual(Set(report.map(\.name)), ["Ithasala", "Isarapha", "Manau", "Radda"])
        let unverified = Set(Tajika.chartWideYogaLimitations)
        XCTAssertEqual(unverified.count, 8)
        XCTAssertTrue(verified.isDisjoint(with: unverified))
        XCTAssertEqual(verified.union(unverified), Set(primary.reportedYogas.map(\.name)))
        // The independent PDF marks Nakata present. Keeping it unverified is
        // a coverage limit; its omission must never be called a matched false.
        XCTAssertTrue(try XCTUnwrap(primary.reportedYogas.first { $0.name == "Nakta" }).active)
        XCTAssertTrue(unverified.contains("Nakta"))
    }
}
