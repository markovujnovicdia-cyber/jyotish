import Foundation
import XCTest
@testable import JyotishCore

final class SolarPeriodTests: XCTestCase {
    private let latitude = 45.45
    private let longitude = 16.0 + 22.0 / 60
    private var zone: TimeZone { TimeZone(identifier: "Europe/Zagreb")! }
    private func date(_ iso: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: iso))
    }
    private func selected(year: Int, month: Int = 1, birth: Date? = nil,
                          zone: TimeZone? = nil) throws -> SolarPeriodSelection {
        try SolarPeriod.select(year: year, monthNumber: month,
            birthDate: birth ?? date("1976-12-26T10:55:00Z"), latitude: latitude,
            longitude: longitude, birthTimeZone: zone ?? self.zone)
    }
    private func resolved(_ at: Date, birth: Date? = nil,
                          zone: TimeZone? = nil) throws -> SolarPeriodSelection {
        try SolarPeriod.resolve(referenceDate: at,
            birthDate: birth ?? date("1976-12-26T10:55:00Z"), latitude: latitude,
            longitude: longitude, birthTimeZone: zone ?? self.zone)
    }

    func testSharedDatesAreExactlyTheExistingAnnualAndMasaDates() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        let annual = try Annual.calculate(birthDate: birth, latitude: latitude, longitude: longitude,
            year: 2026, birthTimeZone: zone, timeConvention: .parasharaLight2000)
        let sun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birth),
                                            timeConvention: .parasharaLight2000)
        let months = try Annual.masa(natalSunLongitude: sun,
            annualJulianDay: annual.chart.julianDay, latitude: latitude, longitude: longitude,
            timeConvention: .parasharaLight2000)
        let selection = try selected(year: 2026)
        XCTAssertEqual(selection.annualStart, annual.returnDate)
        XCTAssertEqual(selection.annualEnd, annual.nextReturnDate)
        XCTAssertEqual(selection.monthStarts, months.map(\.returnDate))
        XCTAssertEqual(selection.referenceDate, annual.returnDate)
    }

    func testAnnualBoundaryUsesTheContainingHalfOpenInterval() throws {
        let next = try selected(year: 2026)
        let before = try resolved(next.annualStart.addingTimeInterval(-1))
        let at = try resolved(next.annualStart)
        XCTAssertEqual(before.year, 2025)
        XCTAssertEqual(before.monthNumber, 12)
        XCTAssertEqual(at.year, 2026)
        XCTAssertEqual(at.monthNumber, 1)
        XCTAssertEqual(at.referenceDate, next.annualStart)
        XCTAssertEqual(at.annualStart, next.annualStart)
        XCTAssertEqual(at.annualEnd, next.annualEnd)
    }

    func testMonthlyBoundaryDoesNotUseTheGregorianMonthNumber() throws {
        let period = try selected(year: 2026)
        let thirdStart = period.monthStarts[2]
        let before = try resolved(thirdStart.addingTimeInterval(-1))
        let at = try resolved(thirdStart)
        XCTAssertEqual(before.monthNumber, 2)
        XCTAssertEqual(at.monthNumber, 3)
        XCTAssertEqual(before.year, at.year)
        XCTAssertEqual(at.referenceDate, thirdStart)
        XCTAssertEqual(at.monthStarts[2], thirdStart)
    }

    func testLateJanuaryBirthResolvesBeforeItsFebruarySolarReturn() throws {
        let birth = try date("1985-01-31T12:00:00Z")
        let annual = try selected(year: 2026, birth: birth)
        XCTAssertGreaterThan(annual.annualStart, try date("2026-01-31T12:00:00Z"))
        let january = try resolved(date("2026-01-15T12:00:00Z"), birth: birth)
        XCTAssertEqual(january.year, 2025)
        XCTAssertEqual(january.monthNumber, 12)
        XCTAssertEqual(try resolved(annual.annualStart, birth: birth).year, 2026)
    }

    func testSelectingEveryMonthInAnotherYearMovesTheSameReviewInstant() throws {
        for year in [2025, 2026, 2027] {
            for month in 1...12 {
                let selection = try selected(year: year, month: month)
                XCTAssertEqual(selection.monthNumber, month)
                XCTAssertEqual(selection.referenceDate, selection.monthStarts[month - 1])
                let again = try resolved(selection.referenceDate)
                XCTAssertEqual(again.year, year, "year \(year), month \(month)")
                XCTAssertEqual(again.monthNumber, month, "year \(year), month \(month)")
                XCTAssertEqual(again.referenceDate, selection.referenceDate)
                XCTAssertEqual(again.monthStarts, selection.monthStarts)
            }
        }
    }

    func testBirthTimezoneAndReturnLabelCanCrossTheUtcYearBoundary() throws {
        let birth = try date("1999-12-31T10:00:00Z")
        let island = try XCTUnwrap(TimeZone(identifier: "Pacific/Kiritimati"))
        let annual = try Annual.calculate(birthDate: birth, latitude: latitude, longitude: longitude,
            year: 2026, birthTimeZone: island, timeConvention: .parasharaLight2000)
        let selected = try self.selected(year: 2026, birth: birth, zone: island)
        XCTAssertEqual(selected.annualStart, annual.returnDate)
        XCTAssertEqual(selected.year, 2026)
        let at = try resolved(selected.annualStart, birth: birth, zone: island)
        XCTAssertEqual(at.year, 2026)
        XCTAssertEqual(at.monthNumber, 1)
    }

    func testDstChangesDoNotReinterpretAbsoluteDatesAndPolarGeometryIsNotNeeded() throws {
        let before = try resolved(date("2026-03-29T00:30:00Z"))
        let after = try resolved(date("2026-03-29T01:30:00Z"))
        XCTAssertEqual(before.year, after.year)
        XCTAssertEqual(before.monthNumber, after.monthNumber)
        XCTAssertEqual(after.referenceDate.timeIntervalSince(before.referenceDate), 3600)
        XCTAssertEqual(before.monthStarts, after.monthStarts)
        let polar = try SolarPeriod.resolve(referenceDate: after.referenceDate,
            birthDate: date("1976-12-26T10:55:00Z"), latitude: 70, longitude: 25,
            birthTimeZone: zone)
        XCTAssertEqual(polar.monthStarts, after.monthStarts)
        XCTAssertEqual(polar.year, after.year)
        XCTAssertEqual(polar.monthNumber, after.monthNumber)
    }

    func testMissingAndUnsupportedPeriodsAreRejectedWithoutSubstituteDates() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        XCTAssertThrowsError(try resolved(birth.addingTimeInterval(-1)))
        XCTAssertThrowsError(try resolved(Date(timeIntervalSince1970: .infinity)))
        XCTAssertThrowsError(try resolved(date("2399-01-01T00:00:00Z")))
        for year in [1799, 1975, 2399] {
            XCTAssertThrowsError(try selected(year: year))
        }
        for month in [0, 13] {
            XCTAssertThrowsError(try selected(year: 2026, month: month))
        }
        XCTAssertThrowsError(try SolarPeriod.resolve(referenceDate: date("2026-01-01T00:00:00Z"),
            birthDate: birth, latitude: 90, longitude: longitude, birthTimeZone: zone))
    }
}
