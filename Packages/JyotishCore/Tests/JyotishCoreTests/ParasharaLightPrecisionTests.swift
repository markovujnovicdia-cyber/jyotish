import Foundation
import XCTest
@testable import JyotishCore

final class ParasharaLightPrecisionTests: XCTestCase {
    private struct Published: Decodable {
        struct Case: Decodable {
            struct Input: Decodable { let jdUt: Double; let latitude: Double; let longitudeEast: Double }
            let id: String
            let input: Input
            let ascendant: Double
            let sripatiMidpoints: [Double]
        }
        let cases: [Case]
    }

    func testDeltaTMatchesIndependentSwiss2000ReferenceEpochsAndDoesNotUse6950TableEnd() throws {
        let cases: [(Double, Double)] = [
            (2_396_758.5, 6.919345147460201), // 1850-01-01
            (2_415_020.5, -2.770299626488905), // 1900-01-01
            (2_433_376.5, 29.259286040129034), // 1950-04-05
            (2_451_727.0, 63.968584636650476), // 2000-07-01 noon
            (2_458_300.5, 69.74796539285546), // 2018-07-01
            (2_458_849.5, 71.56302879308188), // 2020-01-01
            (2_467_797.5, 111.82854037603472), // 2044-07-01
            (2_443_138.954861111, 47.50418247921358), // supplied natal instant
            (2_461_401.7801294327, 82.66882035707852)
        ]
        for (jd, expected) in cases {
            XCTAssertEqual(try Ephemeris.parasharaLightDeltaTSeconds(julianDay: jd), expected, accuracy: 1e-9, "JD \(jd)")
        }
        let tableEnd = 2_451_545 + 19 * 365.2425
        XCTAssertEqual(try Ephemeris.parasharaLightDeltaTSeconds(julianDay: tableEnd), 70, accuracy: 1e-12)
        XCTAssertThrowsError(try Ephemeris.parasharaLightDeltaTSeconds(julianDay: .nan))
        XCTAssertThrowsError(try Ephemeris.parasharaLightDeltaTSeconds(julianDay: .infinity))
        XCTAssertThrowsError(try Ephemeris.parasharaLightDeltaTSeconds(julianDay: 2_000_000))
    }

    func testClosedAngleFormulaMatchesThePublishedWorkedExample() throws {
        let result = try ParasharaLightAngles.calculate(julianDay: 2_448_000.25, latitude: 28.6, longitude: 77.2,
                                                         meanLahiriAyanamsha: 23.5 + 0.1382 / 3600)
        XCTAssertEqual(result.ascendant, 246.6034042587, accuracy: 1e-9)
        XCTAssertEqual(result.midheaven, 194.9769034890 - 11.645415662873 / 3600 - 23.5, accuracy: 1e-9)
        XCTAssertEqual(result.sripatiMidpoints[0], result.ascendant)
        XCTAssertEqual(result.sripatiMidpoints[9], result.midheaven)
        for index in 0..<6 {
            XCTAssertEqual(Astro.normalize(result.sripatiMidpoints[index + 6] - result.sripatiMidpoints[index]), 180, accuracy: 1e-10)
        }
    }

    func testFivePublishedAscendantsAndSixtySripatiMiddlesMatchExternalPL9() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9HouseAnglesPublished", withExtension: "json"))
        let fixture = try JSONDecoder().decode(Published.self, from: Data(contentsOf: url))
        XCTAssertEqual(fixture.cases.count, 5)
        for item in fixture.cases {
            let angles = try Ephemeris.parasharaLightHouseAngles(julianDay: item.input.jdUt,
                                                                  latitude: item.input.latitude, longitude: item.input.longitudeEast)
            XCTAssertEqual(Astro.signedDifference(angles.ascendant - item.ascendant) * 3600, 0,
                           accuracy: 0.00011, item.id + "/Lagna")
            XCTAssertEqual(angles.sripatiMidpoints.count, 12)
            for index in 0..<12 {
                XCTAssertEqual(Astro.signedDifference(angles.sripatiMidpoints[index] - item.sripatiMidpoints[index]) * 3600,
                               0, accuracy: 0.502, "\(item.id) / house \(index + 1)")
            }
            XCTAssertEqual(try Ephemeris.ascendant(julianDay: item.input.jdUt, latitude: item.input.latitude,
                                                    longitude: item.input.longitudeEast, timeConvention: .parasharaLight2000), angles.ascendant)
            XCTAssertEqual(try Ephemeris.sripatiCusps(julianDay: item.input.jdUt, latitude: item.input.latitude,
                                                      longitude: item.input.longitudeEast, timeConvention: .parasharaLight2000), angles.sripatiMidpoints)
        }
    }

    func testProfileSelectionCannotLeakDeltaTOrGeometryIntoLegacyCalls() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-27T06:43:23Z"))
        let current = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.3)
        let historical = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.3, timeConvention: .historical2019Forecast)
        let precise = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.3, timeConvention: .parasharaLight2000)
        XCTAssertNotEqual(precise.ascendantLongitude, historical.ascendantLongitude)
        XCTAssertNotEqual(precise.positions["Mjesec"], historical.positions["Mjesec"])
        let historicalAgain = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.3, timeConvention: .historical2019Forecast)
        let defaultAgain = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.3)
        XCTAssertEqual(historicalAgain.ascendantLongitude, historical.ascendantLongitude)
        XCTAssertEqual(historicalAgain.positions, historical.positions)
        XCTAssertEqual(defaultAgain.ascendantLongitude, current.ascendantLongitude)
        XCTAssertEqual(defaultAgain.positions, current.positions)
    }

    func testMarkoNatalAndStrictAnnualLagnaRoundToBothSuppliedPL9Angles() throws {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb"))
        let natal = try Ephemeris.chart(date: birth, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                       timeConvention: .parasharaLight2000)
        XCTAssertEqual(Astro.signedDifference(natal.ascendantLongitude - (346 + 30.0 / 60 + 55.0 / 3600)) * 3600,
                       0, accuracy: 0.5)
        let annual = try Annual.calculate(birthDate: birth, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                          year: 2026, birthTimeZone: zone, timeConvention: .parasharaLight2000)
        XCTAssertEqual(Astro.signedDifference(annual.chart.ascendantLongitude - (252 + 15.0 / 60 + 23.0 / 3600)) * 3600,
                       0, accuracy: 0.5)
    }

    func testExplicitSwissGeometryPreservesItsCoordinatesAndSelectedTimeProfile() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-27T06:43:23Z"))
        let ordinary = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16.3)
        let explicit = try Ephemeris.chartWithSwissGeometry(date: date, latitude: 45.45, longitude: 16.3)
        XCTAssertEqual(explicit.ascendantLongitude, ordinary.ascendantLongitude)
        XCTAssertEqual(explicit.positions, ordinary.positions)
        let polar = try Ephemeris.chartWithSwissGeometry(date: date, latitude: 80, longitude: 16.3,
                                                         timeConvention: .parasharaLight2000)
        let polarPositions = try Ephemeris.positions(julianDay: polar.julianDay, timeConvention: .parasharaLight2000)
        XCTAssertEqual(polar.positions, polarPositions, "The explicit geometry path must not replace the time profile")
        XCTAssertThrowsError(try Ephemeris.chart(date: date, latitude: 80, longitude: 16.3,
                                                timeConvention: .parasharaLight2000))
        XCTAssertThrowsError(try Ephemeris.chartWithSwissGeometry(date: date, latitude: 90, longitude: 16.3))
    }
}
