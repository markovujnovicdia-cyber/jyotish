import Foundation
import XCTest
@testable import JyotishCore

final class CycleBoundaryTests: XCTestCase {
    func testThirtyHalfOpenTithis() throws {
        for n in 1...30 {
            let angle = Double(n * 12)
            XCTAssertEqual(try TithiPhase.at(moonLongitude: angle.nextDown, sunLongitude: 0).number, n)
            for x in [angle, angle.nextUp] {
                XCTAssertEqual(try TithiPhase.at(moonLongitude: x, sunLongitude: 0).number, n % 30 + 1)
            }
        }
        XCTAssertThrowsError(try TithiPhase.at(moonLongitude: .nan, sunLongitude: 0))
        XCTAssertThrowsError(try TithiPhase.at(moonLongitude: 0, sunLongitude: .infinity))
    }

    func testSunriseAndSunsetChangeDaylightWithoutHora() throws {
        for date in ["2026-03-29","2026-10-25","2026-12-21"] {
            let instant = try XCTUnwrap(ISO8601DateFormatter().date(from: date + "T00:00:00Z"))
            for rise in [true,false] {
                let jd = try Ephemeris.riseOrSet(julianDay: Ephemeris.julianDay(date: instant), latitude: 45.44, longitude: 16.28, isRise: rise)
                for side in [-1.0,1.0] {
                    let day = try Ephemeris.isDaytime(julianDay: jd + side / 24, latitude: 45.44, longitude: 16.28)
                    XCTAssertEqual(day, rise == (side > 0))
                }
            }
        }
    }

    // Bṛhat Jātaka IX.1–7, Iyer pp. 97–99. A, B and C stand for 10, 11 and 12.
    func testDirectTranscriptionOfAllFiftySixLists() throws {
        let verses = [
            "124789AB 36AB 124789AB 3569ABC 569B 67C 124789AB 346ABC",
            "3678AB 1367AB 23569AB 134578AB 1478ABC 34579AB 356B 36AB",
            "356AB 36B 12478AB 356B 6ABC 68BC 14789AB 136AB",
            "569BC 2468AB 124789AB 13569ABC 68BC 1234589B 124789AB 12468AB",
            "1234789AB 2579B 12478AB 124569AB 123478AB 2569AB 356C 1245679AB",
            "8BC 1234589BC 3569BC 3569B 589AB 1234589AB 34589AB 1234589B",
            "12478AB 36B 356ABC 689ABC 56BC 6BC 356B 1346AB"
        ]
        let signs = Dictionary(uniqueKeysWithValues: Ashtakavarga.sourceOrder.map { ($0,0) })
        for (index, line) in verses.enumerated() {
            let places = line.split(separator: " ")
            XCTAssertEqual(places.count, 8)
            for (j, source) in Ashtakavarga.sourceOrder.enumerated() {
                let set = places[j].compactMap { $0.hexDigitValue }
                for sign in 0..<12 {
                    XCTAssertEqual(try Ashtakavarga.isKakshyaActivated(planet: Ashtakavarga.planetOrder[index],
                        signIndex: sign, kakshyaLord: source, sourceSigns: signs), set.contains(sign + 1))
                }
            }
        }
    }

    func testAllFiftySixContributorsReconstructEachUnreducedRow() throws {
        for shift in 0..<12 {
            let signs = Dictionary(uniqueKeysWithValues: Ashtakavarga.sourceOrder.enumerated().map {
                ($0.element, ($0.offset * 5 + shift) % 12)
            })
            let table = try Ashtakavarga.calculate(sourceSigns: signs)
            XCTAssertEqual(table.total, 337)
            for planet in Ashtakavarga.planetOrder {
                let row = try XCTUnwrap(table.bhinna[planet])
                XCTAssertEqual(row.reduce(0,+), Ashtakavarga.totalBindus[planet])
                for sign in 0..<12 {
                    let contributors = try Ashtakavarga.sourceOrder.filter {
                        try Ashtakavarga.isKakshyaActivated(planet: planet, signIndex: sign, kakshyaLord: $0, sourceSigns: signs)
                    }
                    XCTAssertEqual(row[sign], contributors.count)
                }
            }
        }
    }
}
