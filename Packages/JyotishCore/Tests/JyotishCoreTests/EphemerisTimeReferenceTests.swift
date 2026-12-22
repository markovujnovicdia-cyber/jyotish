import Foundation
import XCTest
import CSwissEphemeris
@testable import JyotishCore

final class EphemerisTimeReferenceTests: XCTestCase {
    private let latitude = 45.45
    private let longitude = 16.0 + 22.0 / 60.0

    private func date(_ text: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: text))
    }

    func testMeanNodeSpeedAtProjectedEpochs() throws {
        let cases: [(Double,Double)] = [
            (2458849.5, -0.052992001758434895),
            (2461041.5, -0.05299199601339607),
            (2469807.5, -0.05299198931172619),
            (2524593.5, -0.052991810791149056),
        ]
        for (jd,speed) in cases {
            // Swiss sweph.c differences two angles only 0.001 day apart.
            // A 1e-10 degree platform difference becomes 1e-7 degrees/day.
            let node = try XCTUnwrap(Ephemeris.positions(julianDay: jd)["Rahu"])
            let before = try XCTUnwrap(Ephemeris.positions(julianDay: jd - 0.5)["Rahu"])
            let after = try XCTUnwrap(Ephemeris.positions(julianDay: jd + 0.5)["Rahu"])
            let daily = Astro.signedDifference(after.longitude - before.longitude)
            XCTAssertEqual(daily, speed, accuracy: 3e-8)
            XCTAssertEqual(node.speed, speed, accuracy: 1e-7)
            XCTAssertEqual(node.speed, daily, accuracy: 1e-7)
        }
    }

    func testReturnReachesNatalLongitude() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        let annual = try Annual.calculate(birthDate: birth, latitude: latitude, longitude: longitude, year: 2026)
        let sun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birth))
        XCTAssertEqual(annual.chart.positions["Sunce"]!.longitude, sun, accuracy: 2e-9)
        XCTAssertEqual(annual.chart.ascendantLongitude, try Ephemeris.ascendant(julianDay: annual.chart.julianDay, latitude: latitude, longitude: longitude))
    }

    func testObservedEpochIsStable() throws {
        let jd = Ephemeris.julianDay(date: try date("1976-12-26T10:55:00Z"))
        let natal = try Ephemeris.positions(julianDay: jd)
        _ = try Ephemeris.tropicalPositions(julianDay: 2597600)
        XCTAssertEqual(natal, try Ephemeris.positions(julianDay: jd))
    }

    func testCivilInstantRoundTrip() throws {
        for t in ["1976-12-26T10:55:00Z","2026-12-27T06:43:23Z","2398-12-31T23:59:59Z"] {
            let d = try date(t)
            XCTAssertEqual(Ephemeris.date(julianDay: Ephemeris.julianDay(date: d)).timeIntervalSince(d),0,accuracy: 0.00003)
        }
    }
}
