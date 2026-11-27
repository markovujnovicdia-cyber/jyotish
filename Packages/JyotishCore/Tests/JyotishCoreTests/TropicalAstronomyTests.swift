import XCTest
@testable import JyotishCore

final class TropicalAstronomyTests: XCTestCase {
    func testTropicalAndSiderealCoordinatesStayInSeparateFrames() throws {
        let jd = 2_451_545.0
        let tropical = try Ephemeris.tropicalPositions(julianDay: jd)
        let sidereal = try Ephemeris.positions(julianDay: jd)
        XCTAssertEqual(Set(tropical.keys), Set(Shadbala.planets))
        let sun = try XCTUnwrap(tropical["Sunce"])
        let siderealSun = try XCTUnwrap(sidereal["Sunce"])
        let offset = Astro.normalize(sun.longitude - siderealSun.longitude)
        XCTAssertGreaterThan(offset, 23)
        XCTAssertLessThan(offset, 25)
        for name in Shadbala.planets {
            let position = try XCTUnwrap(tropical[name])
            let siderealPosition = try XCTUnwrap(sidereal[name])
            XCTAssertEqual(Astro.normalize(position.longitude - siderealPosition.longitude),
                           offset, accuracy: 1e-8, name)
            XCTAssertTrue((-90...90).contains(position.latitude))
            XCTAssertGreaterThan(position.distanceAU, 0)
        }
    }

    func testTropicalCallsRestoreTheirOwnTimeConvention() throws {
        let jd = 2_461_402.5
        let baseline = try Ephemeris.tropicalPositions(julianDay: jd, timeConvention: .currentSwiss)
        _ = try Ephemeris.tropicalPositions(julianDay: jd, timeConvention: .historical2019Forecast)
        XCTAssertEqual(try Ephemeris.tropicalPositions(julianDay: jd, timeConvention: .currentSwiss), baseline)
    }

    func testInvalidAstronomicalDatesAreRejected() {
        for jd in [Double.nan, .infinity, 0] {
            XCTAssertThrowsError(try Ephemeris.tropicalPositions(julianDay: jd))
        }
    }
}
