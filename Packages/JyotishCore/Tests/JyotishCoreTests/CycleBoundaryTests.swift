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
