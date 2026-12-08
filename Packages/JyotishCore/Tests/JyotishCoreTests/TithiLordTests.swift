import XCTest
@testable import JyotishCore

final class TithiLordTests: XCTestCase {
    func testEveryPlanetaryRulerMatchesThePublishedTable() throws {
        // Rao, Table 3, p12: both pakshas, including its two separate final rows.
        let expected = [
            "Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn", "Rahu",
            "Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn",
            "Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn", "Rahu",
            "Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Rahu"
        ]
        for (index, lord) in expected.enumerated() {
            XCTAssertEqual(try TithiLord.planet(number: index + 1), lord, "Tithi \(index + 1)")
        }
    }

    func testFullAndNewMoonHaveTheirSeparatePlanetaryLords() throws {
        XCTAssertEqual(try TithiLord.planet(number: 15), "Saturn")
        XCTAssertEqual(try TithiLord.planet(number: 30), "Rahu")
        XCTAssertEqual(try TithiLord.planet(number: 6), "Venera")
        XCTAssertEqual(try TithiLord.planet(number: 21), "Venera")
        XCTAssertEqual(try TithiLord.planet(number: 14), "Venera")
        XCTAssertEqual(try TithiLord.planet(number: 29), "Venera")
    }

    func testInvalidTithiNumbersAreRejectedBeforeArithmetic() {
        for invalid in [Int.min, -1, 0, 31, Int.max] {
            XCTAssertThrowsError(try TithiLord.planet(number: invalid)) { error in
                guard case TithiPraveshaError.invalidInput = error else {
                    return XCTFail("Expected an explicit invalid tithi error, got \(error)")
                }
            }
        }
    }
}
