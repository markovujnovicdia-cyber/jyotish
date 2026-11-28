import Foundation
import XCTest
@testable import JyotishCore

/// Retained six-family legacy-profile comparisons. Current app coverage and
/// the three newly supplied years are checked by TajikaNovemberReportsTests.
final class TajikaPLCoverageTests: XCTestCase {
    private struct YogaReference: Decodable {
        let name: String
        let sourceName: String
        let active: Bool
        let pairs: [[String]]
    }
    private struct ReportReference: Decodable {
        let sourceFile: String
        let sourceSha256: String
        let reportedYogas: [YogaReference]
    }
    private struct ChartReference: Decodable {
        struct Annual: Decodable {
            struct Position: Decodable {
                let name: String
                let longitude: Double
                let speed: Double?
            }
            let positions: [Position]
        }
        let annual: Annual
    }

    private let comparedNames: Set<String> = [
        "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Manau", "Kambula"
    ]

    private func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }

    private func pairKey(_ pair: [String]) -> String { pair.sorted().joined(separator: "/") }

    private func sourceChart() throws -> (positions: [String: PlanetPosition], ascendantSign: Int) {
        let reference = try load("PL9UploadedReports", as: ChartReference.self)
        let ascendant = try XCTUnwrap(reference.annual.positions.first(where: { $0.name == "Lagna" }))
        let positions = Dictionary(uniqueKeysWithValues: reference.annual.positions.compactMap { position -> (String, PlanetPosition)? in
            guard Tajika.planets.contains(position.name), let speed = position.speed else { return nil }
            return (position.name, PlanetPosition(name: position.name, longitude: position.longitude, speed: speed))
        })
        XCTAssertEqual(positions.count, 7)
        return (positions, Int(ascendant.longitude / 30))
    }

    func testSupportedPresentAndAbsentConditionsMatchExternalPDF() throws {
        let reference = try load("PL9TajikaReport", as: ReportReference.self)
        let chart = try sourceChart()
        let report = try Tajika.activeYogas(positions: chart.positions, ascendantSign: chart.ascendantSign)
        // These are exact pair-set comparisons, not just positive spot checks.
        // False Iqabala/Induvara/Kamboola statuses also come from the PDF.
        for expected in reference.reportedYogas where comparedNames.contains(expected.name) {
            let actual = report.first(where: { $0.name == expected.name })
            XCTAssertEqual(actual != nil, expected.active, expected.sourceName)
            let actualPairs = Set(actual?.formations.map { pairKey($0.pair) } ?? [])
            XCTAssertEqual(actualPairs, Set(expected.pairs.map(pairKey)), expected.sourceName)
        }
        XCTAssertEqual(Set(report.map(\.name)), ["Ithasala", "Isarapha", "Manau"])
    }

    func testAllSixteenReferenceNamesHaveAnExplicitCoverageStatus() throws {
        let reference = try load("PL9TajikaReport", as: ReportReference.self)
        XCTAssertEqual(reference.sourceFile, "ta.pdf")
        XCTAssertEqual(reference.sourceSha256, "fd161a6a0a3ef9234e987060edaecbbb26d6e4a65b1d453c1cd4a3953f130263")
        XCTAssertEqual(reference.reportedYogas.count, 16)
        let allNames = Set(reference.reportedYogas.map(\.name))
        XCTAssertEqual(allNames.count, 16)
        let unavailable = Set(Tajika.legacyChartWideYogaLimitations)
        XCTAssertTrue(comparedNames.isDisjoint(with: unavailable))
        XCTAssertEqual(comparedNames.union(unavailable), allNames)
        // The source actually reports these two as active. Their omission
        // from our report means unconfirmed coverage, never "not present".
        for name in ["Nakta", "Radda"] {
            XCTAssertTrue(try XCTUnwrap(reference.reportedYogas.first(where: { $0.name == name })).active)
            XCTAssertTrue(unavailable.contains(name))
        }
    }

    func testLegacyAfflictionAndStrengthProxiesAreNotPresentedAsPLResults() throws {
        let chart = try sourceChart()
        let legacy = try Tajika.karyeshaYogas(
            lagnesha: "Mjesec", karyesha: "Jupiter", positions: chart.positions,
            ascendantSign: chart.ascendantSign, speedConvention: .ephemeris,
            aspectConvention: .longitudeBothOrbs
        )
        // The inherited retrograde rule includes Moon/Jupiter in Radda,
        // although the PL Rudda pair list excludes it. Preserve that API
        // for original numerical comparisons without leaking it into PL UI.
        XCTAssertTrue(try XCTUnwrap(legacy.first(where: { $0.name == "Radda" })).found)
        let report = try Tajika.activeYogas(positions: chart.positions, ascendantSign: chart.ascendantSign)
        XCTAssertTrue(report.allSatisfy { !Tajika.legacyChartWideYogaLimitations.contains($0.name) })
    }
}
