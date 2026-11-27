import Foundation
import XCTest

/// Integrity checks for independent source observations only. Mathematical
/// agreement is measured separately; this suite does not claim that the
/// secondary report corpus validates all sixteen yoga predicates.
final class TajikaPublishedFixtureTests: XCTestCase {
    private struct Fixture: Decodable {
        let schemaVersion: Int
        let source: Source
        let familyOrder: [Family]
        let selection: Selection
        let cases: [Reference]
    }
    private struct Source: Decodable { let repository: String, commit: String }
    private struct Family: Decodable { let name: String, sourceName: String }
    private struct Selection: Decodable {
        let reportCount: Int
        let positiveCountsInFamilyOrder: [Int]
    }
    private struct Reference: Decodable {
        let id: String, sourceClock: String, sourcePath: String, sourceSha256: String
        let reportedCompletedYears: Int
        let latitude: Double, ascendantLongitude: Double
        let printedAscendant: String
        let planets: [Position]
        let panchavargiya: [String: [String: Double]]
        let reportedPresence: [Bool]
        let reportedPairStrings: [String]
        let secondaryBenchKnownPending: [String]
    }
    private struct Position: Decodable {
        let name: String
        let longitude: Double, speed: Double
        let printedLongitude: String, printedSpeed: String
    }
    private struct PrimaryFixture: Decodable {
        let sourceFile: String, sourceSha256: String
        let reportedYogas: [PrimaryYoga]
    }
    private struct PrimaryYoga: Decodable {
        let name: String
        let active: Bool
        let pairs: [[String]]
    }
    private let planetNames: Set<String> = [
        "Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"
    ]

    private func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }

    private func degrees(_ value: String) throws -> Double {
        let negative = value.hasPrefix("-")
        let parts = value.trimmingCharacters(in: CharacterSet(charactersIn: "+-"))
            .split(separator: ":").compactMap { Double($0) }
        XCTAssertEqual(parts.count, 3, value)
        guard parts.count == 3 else { throw CocoaError(.coderInvalidValue) }
        let result = parts[0] + parts[1] / 60 + parts[2] / 3600
        return negative ? -result : result
    }

    private func longitude(_ value: String) throws -> Double {
        let pieces = value.split(separator: " ")
        XCTAssertEqual(pieces.count, 2, value)
        guard pieces.count == 2 else { throw CocoaError(.coderInvalidValue) }
        let signs = ["Ari", "Tau", "Gem", "Can", "Leo", "Vir", "Lib", "Sco", "Sag", "Cap", "Aqu", "Pis"]
        let sign = try XCTUnwrap(signs.firstIndex(of: String(pieces[0])))
        return Double(sign * 30) + (try degrees(String(pieces[1])))
    }

    func testPinnedAnnualObservationsKeepCompleteAnglesAndSixteenExplicitFields() throws {
        let fixture = try load("PL9TajikaPublished", as: Fixture.self)
        XCTAssertEqual(fixture.schemaVersion, 1)
        XCTAssertEqual(fixture.source.repository, "https://github.com/rhuan28/ganaka")
        XCTAssertEqual(fixture.source.commit, "08589fa0c0b2b75bb4c99303016f1c651f610035")
        XCTAssertEqual(fixture.cases.count, 12)
        XCTAssertEqual(fixture.selection.reportCount, 12)
        XCTAssertEqual(fixture.familyOrder.count, 16)
        XCTAssertEqual(Set(fixture.familyOrder.map(\.name)).count, 16)
        XCTAssertEqual(fixture.cases.filter { $0.sourceClock == "2000" }.count, 6)
        XCTAssertEqual(fixture.cases.filter { $0.sourceClock == "2030" }.count, 6)
        XCTAssertEqual(fixture.cases.filter { $0.latitude >= 0 }.count, 6)
        for reference in fixture.cases {
            let context = reference.sourceClock + "/" + reference.id
            XCTAssertTrue((0...120).contains(reference.reportedCompletedYears), context)
            XCTAssertLessThanOrEqual(abs(reference.latitude), 65, context)
            XCTAssertEqual(reference.sourcePath,
                           "packages/oracle/fixtures-varshaphala/\(context).json")
            XCTAssertEqual(reference.sourceSha256.count, 64, context)
            XCTAssertTrue(reference.sourceSha256.allSatisfy(\.isHexDigit), context)
            XCTAssertEqual(reference.reportedPresence.count, 16, context)
            XCTAssertEqual(reference.reportedPairStrings.count, 16, context)
            XCTAssertEqual(Set(reference.planets.map(\.name)), planetNames, context)
            XCTAssertEqual(Set(reference.panchavargiya.keys), planetNames, context)
            XCTAssertEqual(reference.ascendantLongitude, try longitude(reference.printedAscendant), accuracy: 1e-12)
            for position in reference.planets {
                XCTAssertEqual(position.longitude, try longitude(position.printedLongitude), accuracy: 1e-12)
                XCTAssertEqual(position.speed, try degrees(position.printedSpeed), accuracy: 1e-12)
                XCTAssertTrue(position.longitude.isFinite && (0..<360).contains(position.longitude))
                XCTAssertTrue(position.speed.isFinite)
            }
        }
        let measuredCounts = (0..<16).map { i in fixture.cases.filter { $0.reportedPresence[i] }.count }
        XCTAssertEqual(measuredCounts, fixture.selection.positiveCountsInFamilyOrder)
        XCTAssertEqual(measuredCounts, [3, 0, 12, 9, 0, 0, 9, 6, 0, 0, 10, 1, 0, 1, 3, 0])
    }

    func testRarePositivesAndSourceBenchDisagreementsRemainUnmodified() throws {
        let fixture = try load("PL9TajikaPublished", as: Fixture.self)
        let tambira = try XCTUnwrap(fixture.cases.first { $0.id == "ref-0129" && $0.sourceClock == "2000" })
        XCTAssertEqual(tambira.sourceSha256, "aba3dc6a232b11619bfcd6b1904f61b086ac815ee5e89c69cbc4682f119653aa")
        XCTAssertTrue(tambira.reportedPresence[13])
        XCTAssertEqual(tambira.reportedPairStrings[13], "")
        XCTAssertEqual(tambira.secondaryBenchKnownPending, ["yoga Tambira"])
        let duphali = try XCTUnwrap(fixture.cases.first { $0.id == "ref-0095" && $0.sourceClock == "2030" })
        XCTAssertEqual(duphali.sourceSha256, "f1489facd33cf22b961dbb89135999fbb91fdecd6bd5af27c667525e99228af5")
        XCTAssertTrue(duphali.reportedPresence[11])
        XCTAssertEqual(duphali.reportedPairStrings[11], "moon-sun")
        XCTAssertEqual(duphali.secondaryBenchKnownPending, ["yoga Kamboola planets"])
    }

    func testUserPDFRetainsNakataPositiveAbsentFromTheSecondaryCorpus() throws {
        let primary = try load("PL9TajikaReport", as: PrimaryFixture.self)
        let published = try load("PL9TajikaPublished", as: Fixture.self)
        XCTAssertEqual(primary.sourceFile, "ta.pdf")
        XCTAssertEqual(primary.sourceSha256, "fd161a6a0a3ef9234e987060edaecbbb26d6e4a65b1d453c1cd4a3953f130263")
        XCTAssertEqual(primary.reportedYogas.count, 16)
        let nakata = try XCTUnwrap(primary.reportedYogas.first { $0.name == "Nakta" })
        XCTAssertTrue(nakata.active)
        let pairs = Set(nakata.pairs.map { $0.sorted().joined(separator: "/") })
        XCTAssertEqual(pairs, ["Mars/Merkur", "Mars/Sunce", "Jupiter/Merkur", "Jupiter/Sunce"])
        XCTAssertTrue(published.cases.allSatisfy { !$0.reportedPresence[4] })
        // These are conflicting source observations, not a production rule
        // that Nakata must always be absent or a claim of sixteen-way parity.
    }
}
