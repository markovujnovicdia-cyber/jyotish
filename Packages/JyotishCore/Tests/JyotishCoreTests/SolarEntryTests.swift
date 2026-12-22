import Foundation
import XCTest
@testable import JyotishCore

final class SolarEntryTests: XCTestCase {
    func testConfirmedBirthZoneUsesUTCPlusOneWithNoDST() throws {
        let wall = try XCTUnwrap(BirthMoment.calendar.date(from: DateComponents(
            year: 1976, month: 12, day: 26, hour: 11, minute: 55, second: 0
        )))
        let candidates = try BirthMoment.candidates(wallClock: wall, zoneID: "Europe/Zagreb")
        let expected = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        XCTAssertEqual(candidates, [expected])
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb"))
        XCTAssertEqual(zone.secondsFromGMT(for: expected), 3600)
        XCTAssertFalse(zone.isDaylightSavingTime(for: expected))
    }

    func testSripatiHelperReturnsTwelveFiniteAnglesAndRejectsInvalidInputs() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-27T06:43:23Z"))
        let jd = Ephemeris.julianDay(date: date)
        let cusps = try Ephemeris.sripatiCusps(julianDay: jd, latitude: 45.45, longitude: 16 + 22.0 / 60)
        XCTAssertEqual(cusps.count, 12)
        XCTAssertTrue(cusps.allSatisfy { $0.isFinite && (0..<360).contains($0) })
        XCTAssertEqual(cusps[0], try Ephemeris.ascendant(julianDay: jd, latitude: 45.45, longitude: 16 + 22.0 / 60), accuracy: 1e-10)
        for index in 0..<6 {
            XCTAssertEqual(Astro.normalize(cusps[index + 6] - cusps[index]), 180, accuracy: 1e-10)
        }
        XCTAssertThrowsError(try Ephemeris.sripatiCusps(julianDay: .nan, latitude: 45.45, longitude: 16))
        XCTAssertThrowsError(try Ephemeris.sripatiCusps(julianDay: jd, latitude: 90, longitude: 16))
        XCTAssertThrowsError(try Ephemeris.sripatiCusps(julianDay: jd, latitude: 45.45, longitude: 181))
    }

    // pyswisseph 2.10.03. Newton iteration on solar longitude using instantaneous speed.
    func testSwissReturnsAndFiveMonthlyOffices() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "SwissReturns", withExtension: "json"))
        let reference = try JSONDecoder().decode([[Double]].self, from: Data(contentsOf: url))
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let annual = try Annual.calculate(birthDate: birth, latitude: 45.45, longitude: 16 + 22.0 / 60,
            year: 2026, birthTimeZone: TimeZone(identifier: "Europe/Zagreb")!)
        let months = try Annual.masa(natalSunLongitude: annual.chart.positions["Sunce"]!.longitude,
            annualJulianDay: annual.chart.julianDay, latitude: annual.latitude, longitude: annual.longitude, annualContext: annual)
        XCTAssertEqual(months.count, 12)
        XCTAssertEqual(reference.count, 12)
        for (i, month) in months.enumerated() {
            let chart = month.chart, row = reference[i]
            XCTAssertEqual(chart.julianDay, row[0], accuracy: 3e-9)
            XCTAssertEqual(chart.ascendantLongitude, row[1], accuracy: 0.000002)
            for (j, name) in ["Sunce","Mjesec","Merkur","Venera","Mars","Jupiter","Saturn","Rahu","Ketu"].enumerated() {
                XCTAssertEqual(try XCTUnwrap(chart.positions[name]).longitude, row[j+2], accuracy: 1e-7, name)
            }
            let day = try Ephemeris.isDaytime(julianDay: row[0], latitude: annual.latitude, longitude: annual.longitude)
            let lords = try XCTUnwrap(month.monthLord)
            let light = try XCTUnwrap(chart.positions[day ? "Sunce" : "Mjesec"])
            let triplicity = day ? Varsheshwara.triplicityDay : Varsheshwara.triplicityNight
            let expected = [Astro.signLords[annual.chart.ascendantSign], try XCTUnwrap(month.munthaLord),
                            Astro.signLords[chart.ascendantSign], Astro.signLords[light.signIndex], triplicity[chart.ascendantSign]]
            XCTAssertEqual(lords.candidates.map(\.planet), expected)
            XCTAssertEqual(lords.winner?.strengthScore, lords.candidates.filter(\.aspectsAscendant).map(\.strengthScore).max())
            XCTAssertTrue(month.returnDate < annual.nextReturnDate)
        }
    }
}
