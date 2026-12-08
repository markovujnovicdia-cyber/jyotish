import Foundation
import XCTest
@testable import JyotishCore

final class PanchangaHoraTests: XCTestCase {
    private let zone = TimeZone(identifier: "Europe/Zagreb")!
    private let latitude = 45.45
    private let longitude = 16 + 22.0 / 60
    private func date(_ text: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: text))
    }
    private func chart(at date: Date) throws -> Chart {
        try Ephemeris.chart(date: date, latitude: latitude, longitude: longitude,
                            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .parasharaLight2000)
    }

    func testEqualHourSequenceAndExactHalfOpenBoundaries() throws {
        let sunrise = try date("2026-03-29T04:30:00Z")
        let sunday = ["Sunce", "Venera", "Merkur", "Mjesec", "Saturn", "Jupiter", "Mars"]
        for index in 0..<25 {
            let start = sunrise.addingTimeInterval(Double(index) * 3600)
            let result = try PanchangaHora.hour(at: start, sunrise: sunrise, weekday: 0)
            XCTAssertEqual(result.number, index + 1)
            XCTAssertEqual(result.lord, sunday[index % 7])
            XCTAssertEqual(result.sunrise, sunrise)
            XCTAssertEqual(result.start, start)
            XCTAssertEqual(result.end, start.addingTimeInterval(3600))
            if index > 0 {
                let before = try PanchangaHora.hour(at: start.addingTimeInterval(-0.001), sunrise: sunrise, weekday: 0)
                XCTAssertEqual(before.number, index)
                XCTAssertEqual(before.lord, sunday[(index - 1) % 7])
            }
        }
        // PL9's equal-hour numbering is not capped at twenty-four.
        XCTAssertEqual(try PanchangaHora.hour(at: sunrise.addingTimeInterval(24 * 3600),
                                            sunrise: sunrise, weekday: 0).number, 25)
    }

    func testFirstHourBelongsToEachVedicWeekdayLord() throws {
        let sunrise = try date("2026-03-29T04:30:00Z")
        let expected = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        for weekday in 0..<7 {
            let result = try PanchangaHora.hour(at: sunrise, sunrise: sunrise, weekday: weekday)
            XCTAssertEqual(result.lord, expected[weekday])
            XCTAssertEqual(result.number, 1)
        }
    }

    func testRealMarkoBirthFindsPanchangaSunriseAndFifthSaturnHour() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        let natal = try chart(at: birth)
        let result = try PanchangaHora.calculate(chart: natal, latitude: latitude,
                                                longitude: longitude, timeZone: zone)
        // Independent pyswisseph 2.10.3.2 geometric Lagna–Sun root with the
        // bundled ephemerides is 06:39:14 UT. Its modern Swiss geometry is not
        // an independent PL9 export; this window checks the event and hour.
        XCTAssertEqual(result.sunrise.timeIntervalSince1970,
                       try date("1976-12-26T06:39:14Z").timeIntervalSince1970, accuracy: 120)
        XCTAssertEqual(result.number, 5)
        XCTAssertEqual(result.lord, "Saturn")
        XCTAssertLessThanOrEqual(result.start, birth)
        XCTAssertGreaterThan(result.end, birth)
        let riseJD = Ephemeris.julianDay(date: result.sunrise)
        let riseLagna = try Ephemeris.ascendant(julianDay: riseJD, latitude: latitude,
                                              longitude: longitude, timeConvention: .parasharaLight2000)
        let riseSun = try Ephemeris.sunLongitude(julianDay: riseJD, timeConvention: .parasharaLight2000)
        XCTAssertLessThan(abs(Astro.signedDifference(riseLagna - riseSun)), 0.05)
        XCTAssertEqual(try PanchangaHora.vedicWeekday(chart: natal, timeZone: zone), 0)
    }

    func testBeforeSunriseUsesPreviousWeekdayAndPrecedingSunrise() throws {
        let instant = try date("1976-12-26T03:00:00Z")
        let preDawn = try chart(at: instant)
        XCTAssertEqual(try PanchangaHora.vedicWeekday(chart: preDawn, timeZone: zone), 6)
        let result = try PanchangaHora.calculate(chart: preDawn, latitude: latitude,
                                                longitude: longitude, timeZone: zone)
        var local = Calendar(identifier: .gregorian)
        local.timeZone = zone
        XCTAssertEqual(local.component(.day, from: result.sunrise), 25)
        XCTAssertLessThan(result.sunrise, instant)
        XCTAssertEqual(result.number, 21)
        XCTAssertEqual(result.lord, "Mjesec")
        XCTAssertLessThanOrEqual(result.start, instant)
        XCTAssertGreaterThan(result.end, instant)
    }

    func testInstantsOnEitherSideOfTheComputedSunriseChooseTheirOwnDay() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        let daytime = try PanchangaHora.calculate(chart: chart(at: birth), latitude: latitude,
                                                  longitude: longitude, timeZone: zone)
        let before = daytime.sunrise.addingTimeInterval(-1)
        let after = daytime.sunrise.addingTimeInterval(1)
        let previous = try PanchangaHora.calculate(chart: chart(at: before), latitude: latitude,
                                                  longitude: longitude, timeZone: zone)
        let current = try PanchangaHora.calculate(chart: chart(at: after), latitude: latitude,
                                                 longitude: longitude, timeZone: zone)
        XCTAssertLessThan(previous.sunrise, daytime.sunrise.addingTimeInterval(-12 * 3600))
        XCTAssertGreaterThanOrEqual(previous.number, 24)
        XCTAssertLessThanOrEqual(previous.start, before)
        XCTAssertGreaterThan(previous.end, before)
        XCTAssertEqual(current.number, 1)
        XCTAssertEqual(current.lord, "Sunce")
        XCTAssertEqual(current.sunrise.timeIntervalSince1970,
                       daytime.sunrise.timeIntervalSince1970, accuracy: 1)
        XCTAssertLessThanOrEqual(current.start, after)
        XCTAssertGreaterThan(current.end, after)
    }

    func testWeekdayUsesTheIANAOffsetAtTheInstantIncludingDST() throws {
        // Synthetic day geometry isolates the civil-date/offset component
        // from the separately tested sunrise and horizon calculations.
        func dayChart(_ date: Date) -> Chart {
            Chart(julianDay: Ephemeris.julianDay(date: date), ascendantLongitude: 10,
                  positions: ["Sunce": PlanetPosition(name: "Sunce", longitude: 0, speed: 1)])
        }
        let before = try date("2026-03-28T22:30:00Z") // Saturday 23:30 CET.
        let after = try date("2026-03-29T22:30:00Z") // Monday 00:30 CEST.
        XCTAssertEqual(zone.secondsFromGMT(for: before), 3600)
        XCTAssertEqual(zone.secondsFromGMT(for: after), 7200)
        XCTAssertEqual(try PanchangaHora.vedicWeekday(chart: dayChart(before), timeZone: zone), 6)
        XCTAssertEqual(try PanchangaHora.vedicWeekday(chart: dayChart(after), timeZone: zone), 1)
        let preDawn = try chart(at: date("2026-03-29T01:15:00Z"))
        XCTAssertEqual(try PanchangaHora.vedicWeekday(chart: preDawn, timeZone: zone), 6)
    }

    func testInvalidCoordinatesDatesAndUnavailablePolarHoursAreRejected() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        let natal = try chart(at: birth)
        for lat in [Double.nan, 90, -90, 65.01, -65.01] {
            XCTAssertThrowsError(try PanchangaHora.calculate(chart: natal, latitude: lat,
                                                            longitude: longitude, timeZone: zone))
        }
        for lon in [Double.nan, Double.infinity, 180.01] {
            XCTAssertThrowsError(try PanchangaHora.calculate(chart: natal, latitude: latitude,
                                                            longitude: lon, timeZone: zone))
        }
        let invalid = Chart(julianDay: .infinity, ascendantLongitude: 0, positions: natal.positions)
        XCTAssertThrowsError(try PanchangaHora.calculate(chart: invalid, latitude: latitude,
                                                        longitude: longitude, timeZone: zone))
        XCTAssertThrowsError(try PanchangaHora.hour(at: birth.addingTimeInterval(-1), sunrise: birth, weekday: 0))
        XCTAssertThrowsError(try PanchangaHora.hour(at: birth.addingTimeInterval(26 * 3600), sunrise: birth, weekday: 0))
        XCTAssertThrowsError(try PanchangaHora.hour(at: birth, sunrise: birth, weekday: 7))
        XCTAssertThrowsError(try PanchangaHora.hour(at: Date(timeIntervalSince1970: .nan), sunrise: birth, weekday: 0))
    }
}
