import Foundation
import XCTest
@testable import JyotishCore

final class MeanNodeTests: XCTestCase {
    private func date(_ text: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: text))
    }

    func testMeanNodesAgainstSwissEphemeris() throws {
        // pyswisseph 2.10.03 MEAN_NODE, Lahiri, FLG_SIDEREAL | FLG_SPEED | FLG_SWIEPH
        let references: [(String, Double)] = [
            ("1976-12-26T10:55:00Z", 186.64076388597962),
            ("2026-12-27T06:43:23Z", 298.85694764063135)
        ]
        for (instant, rahuReference) in references {
            let jd = Ephemeris.julianDay(date: try date(instant))
            let positions = try Ephemeris.positions(julianDay: jd, nodeConvention: .swissSidereal)
            let rahu = try XCTUnwrap(positions["Rahu"])
            let ketu = try XCTUnwrap(positions["Ketu"])
            XCTAssertEqual(Astro.signedDifference(rahu.longitude - rahuReference), 0,
                           accuracy: 1.0 / 3600, instant)
            XCTAssertEqual(Astro.signedDifference(ketu.longitude - Astro.normalize(rahuReference + 180)), 0,
                           accuracy: 1.0 / 3600, instant)
            XCTAssertEqual(Astro.normalize(ketu.longitude - rahu.longitude), 180, accuracy: 1e-12)
            XCTAssertEqual(ketu.speed, rahu.speed)
            XCTAssertEqual(rahu.longitude, rahuReference, accuracy: 1e-8)
        }
    }

    func testAnnualMeanNodeSpeed() throws {
        let jd = Ephemeris.julianDay(date: try date("2026-12-27T06:43:23Z"))
        let positions = try Ephemeris.positions(julianDay: jd)
        let reference = -0.05299201155236653
        for name in ["Rahu", "Ketu"] {
            let position = try XCTUnwrap(positions[name])
            XCTAssertEqual(position.speed, reference, accuracy: 1.0 / 3600, name)
            XCTAssertTrue(position.isRetrograde)
        }
    }

    func testDefaultAndExplicitSwissNodesAgree() throws {
        for instant in ["1976-12-26T10:55:00Z", "2026-12-27T06:43:23Z"] {
            let at = try date(instant)
            let legacy = try Ephemeris.chart(date: at, latitude: 45.45, longitude: 16.0 + 22.0 / 60.0)
            let alternative = try Ephemeris.chart(date: at, latitude: 45.45, longitude: 16.0 + 22.0 / 60.0,
                                                   nodeConvention: .swissSidereal)
            XCTAssertEqual(alternative.ascendantLongitude, legacy.ascendantLongitude)
            XCTAssertEqual(alternative.julianDay, legacy.julianDay)
            for name in Tajika.planets {
                XCTAssertEqual(alternative.positions[name], legacy.positions[name], name)
            }
        }
    }

    func testNodeSpeedAgreesWithNumericalDerivativeOfItsLongitude() throws {
        let step = 0.001 // days; a much shorter check than the bridge's one-day ayanamsha difference.
        for instant in ["1976-12-26T10:55:00Z", "2026-12-27T06:43:23Z"] {
            let jd = Ephemeris.julianDay(date: try date(instant))
            let center = try XCTUnwrap(Ephemeris.positions(julianDay: jd, nodeConvention: .swissSidereal)["Rahu"])
            let before = try XCTUnwrap(Ephemeris.positions(julianDay: jd - step, nodeConvention: .swissSidereal)["Rahu"])
            let after = try XCTUnwrap(Ephemeris.positions(julianDay: jd + step, nodeConvention: .swissSidereal)["Rahu"])
            let derivative = Astro.signedDifference(after.longitude - before.longitude) / (2 * step)
            // Numerical differentiation permits 0.0036 arcsecond/day here;
            // this budget is separate from the printed report's precision.
            XCTAssertEqual(center.speed, derivative, accuracy: 1e-6, instant)
        }
    }

    func testInterleavingDatesDoesNotChangeMeanNode() throws {
        let first = Ephemeris.julianDay(date: try date("1976-12-26T10:55:00Z"))
        let second = Ephemeris.julianDay(date: try date("2026-12-27T06:43:23Z"))
        let original = try Ephemeris.positions(julianDay: first)
        _ = try Ephemeris.positions(julianDay: second, nodeConvention: .swissSidereal)
        let alternative = try Ephemeris.positions(julianDay: first, nodeConvention: .swissSidereal)
        XCTAssertEqual(try Ephemeris.positions(julianDay: first), original)
        XCTAssertEqual(try Ephemeris.positions(julianDay: first, nodeConvention: .swissSidereal), original)
        XCTAssertEqual(try Ephemeris.positions(julianDay: first, nodeConvention: .swissSidereal), alternative)
        XCTAssertNotEqual(try Ephemeris.positions(julianDay: second)["Rahu"], original["Rahu"])
    }
}
