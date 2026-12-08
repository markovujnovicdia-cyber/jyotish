import Foundation
import XCTest
@testable import JyotishCore

final class TithiPraveshaTests: XCTestCase {
    private let latitude = 45.45
    private let longitude = 16 + 22.0 / 60
    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }
    private func report(at review: Date, birth: Date? = nil,
                        zone: TimeZone = TimeZone(identifier: "Europe/Zagreb")!) throws -> TithiPraveshaReport {
        try TithiPravesha.calculate(birthDate: birth ?? date("1976-12-26T10:55:00Z"),
            latitude: latitude, longitude: longitude, referenceDate: review, birthTimeZone: zone)
    }

    func testThirtyPhasesWrapAndCarryTheLiteralFivefoldMeaning() throws {
        let meanings = ["Nanda · radost", "Bhadra · dobrobit", "Jaya · pobjeda",
                        "Rikta · praznina", "Purna · punoća"]
        for index in 0..<30 {
            let phase = try TithiPhase.at(moonLongitude: Double(index) * 12 + 6, sunLongitude: 0)
            XCTAssertEqual(phase.number, index + 1)
            XCTAssertEqual(phase.numberInPaksha, index % 15 + 1)
            XCTAssertEqual(phase.paksha, index < 15 ? "Shukla" : "Krishna")
            XCTAssertEqual(phase.fractionElapsed, 0.5, accuracy: 1e-12)
            XCTAssertEqual(phase.shortMeaning, meanings[index % 5])
        }
        XCTAssertEqual(try TithiPhase.at(moonLongitude: 360, sunLongitude: 0).number, 1)
        XCTAssertEqual(try TithiPhase.at(moonLongitude: -0.001, sunLongitude: 0).name, "Amavasya")
        XCTAssertEqual(try TithiPhase.at(moonLongitude: 168, sunLongitude: 0).name, "Purnima")
        XCTAssertEqual(try TithiPhase.at(moonLongitude: 180, sunLongitude: 0).paksha, "Krishna")
        XCTAssertThrowsError(try TithiPhase.at(moonLongitude: .nan, sunLongitude: 0))
        XCTAssertThrowsError(try TithiPhase.at(moonLongitude: 0, sunLongitude: .infinity))
        let huge = try TithiPhase.at(moonLongitude: 1e308, sunLongitude: -1e308)
        XCTAssertTrue((1...30).contains(huge.number))
        XCTAssertTrue(huge.elongation.isFinite)
    }

    func testRealAnnualAndEveryMonthlyReturnRestoreExactNatalElongation() throws {
        let result = try report(at: date("2027-03-01T12:00:00Z"))
        XCTAssertEqual(result.annualYear, 2026)
        XCTAssertEqual(result.natal.number, 6)
        XCTAssertEqual(result.natal.name, "Shashthi")
        // Independent pyswisseph 2.10.3.2 check with bundled Swiss files,
        // Lahiri/modern DeltaT: Jan14 2027 01:53:37 UT. The generous two-minute
        // window admits this app's explicit historical PL9 DeltaT profile;
        // exact residuals below establish the selected phase, not PL9 parity.
        XCTAssertEqual(result.annual.date.timeIntervalSince1970,
                       try date("2027-01-14T01:53:37Z").timeIntervalSince1970, accuracy: 120)
        XCTAssertEqual(result.natal.elongation, 68.798328537, accuracy: 0.001)
        XCTAssertEqual(result.months.count, 12)
        XCTAssertEqual(result.months.first?.date, result.annual.date)
        XCTAssertLessThanOrEqual(result.annual.date, result.referenceDate)
        XCTAssertGreaterThan(result.nextAnnualDate, result.referenceDate)
        for (index, entry) in result.months.enumerated() {
            let angle = Astro.normalize(entry.chart.positions["Mjesec"]!.longitude - entry.chart.positions["Sunce"]!.longitude)
            XCTAssertLessThan(abs(Astro.signedDifference(angle - result.natal.elongation)), 1e-6)
            XCTAssertEqual(entry.monthNumber, index + 1)
            XCTAssertEqual(entry.phase, result.natal)
            XCTAssertEqual(entry.chart.positions.count, 9)
            XCTAssertLessThan(entry.date, result.nextAnnualDate)
            if index > 0 {
                let days = entry.date.timeIntervalSince(result.months[index - 1].date) / 86400
                XCTAssertGreaterThan(days, 29)
                XCTAssertLessThan(days, 30)
            }
        }
    }

    func testThirteenthLunationIsRetainedAndNotForcedIntoSolarMonthTwelve() throws {
        let result = try report(at: date("2026-12-31T12:00:00Z"))
        XCTAssertEqual(result.annualYear, 2025)
        XCTAssertEqual(result.months.count, 13)
        XCTAssertEqual(result.activeMonthNumber, 13)
        XCTAssertEqual(Set(result.months.map(\.monthNumber)), Set(1...13))
        XCTAssertEqual(Set(result.months.map(\.date)).count, 13)
        XCTAssertLessThan(result.months[12].date, result.nextAnnualDate)
        XCTAssertGreaterThan(result.nextAnnualDate, try date("2027-01-01T00:00:00Z"))
    }

    func testFirstOfTwoReturnsInNatalSunSignIsAnnualAndTheSecondRemainsMonthly() throws {
        // Independent pyswisseph 2.10.3.2/bundled Swiss/Lahiri example:
        // birth Jun1 1985 12UT gives Sun47.2819468 and elongation156.9388817.
        // In 2030 the exact phase occurs May15 (Sun30.765605) and Jun14
        // (Sun58.874133), both in Taurus. Assert dates and ordering rather
        // than modern-vs-historical DeltaT agreement to a particular second.
        let birth = try date("1985-06-01T12:00:00Z")
        let result = try report(at: date("2030-06-01T12:00:00Z"), birth: birth)
        XCTAssertEqual(result.annualYear, 2030)
        XCTAssertEqual(result.activeMonthNumber, 1)
        let first = result.annual
        let second = try XCTUnwrap(result.months.first { $0.monthNumber == 2 })
        let utc = BirthMoment.calendar
        let firstDate = utc.dateComponents([.year, .month, .day], from: first.date)
        let secondDate = utc.dateComponents([.year, .month, .day], from: second.date)
        XCTAssertEqual(firstDate.year, 2030)
        XCTAssertEqual(firstDate.month, 5)
        XCTAssertEqual(firstDate.day, 15)
        XCTAssertEqual(secondDate.year, 2030)
        XCTAssertEqual(secondDate.month, 6)
        XCTAssertEqual(secondDate.day, 14)
        XCTAssertLessThan(first.date, second.date)
        for entry in [first, second] {
            XCTAssertEqual(entry.chart.positions["Sunce"]?.signIndex, 1)
            let phase = Astro.normalize(entry.chart.positions["Mjesec"]!.longitude - entry.chart.positions["Sunce"]!.longitude)
            XCTAssertLessThan(abs(Astro.signedDifference(phase - result.natal.elongation)), 1e-6)
        }
    }

    func testAnnualAndMonthlyBoundariesBelongToTheirNewHalfOpenCycle() throws {
        let result = try report(at: date("2027-03-01T12:00:00Z"))
        let beforeAnnual = try report(at: result.annual.date.addingTimeInterval(-1))
        let atAnnual = try report(at: result.annual.date)
        XCTAssertEqual(beforeAnnual.annualYear, result.annualYear - 1)
        XCTAssertEqual(atAnnual.annualYear, result.annualYear)
        XCTAssertEqual(atAnnual.activeMonthNumber, 1)
        let boundary = result.months[1].date
        XCTAssertEqual(try report(at: boundary.addingTimeInterval(-1)).activeMonthNumber, 1)
        XCTAssertEqual(try report(at: boundary).activeMonthNumber, 2)
        let next = try report(at: result.nextAnnualDate)
        XCTAssertEqual(next.annualYear, result.annualYear + 1)
        XCTAssertEqual(next.activeMonthNumber, 1)
    }

    func testBirthCalendarAcrossUTCYearAndZeroAgeRemainDefined() throws {
        let birth = try date("1999-12-31T23:15:00Z")
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb"))
        let natalCycle = try report(at: birth, birth: birth, zone: zone)
        XCTAssertEqual(natalCycle.annualYear, 2000)
        XCTAssertLessThanOrEqual(natalCycle.annual.date, birth)
        XCTAssertGreaterThan(natalCycle.nextAnnualDate, birth)
        let later = try report(at: date("2026-06-01T12:00:00Z"), birth: birth, zone: zone)
        XCTAssertLessThanOrEqual(later.annual.date, later.referenceDate)
        XCTAssertGreaterThan(later.nextAnnualDate, later.referenceDate)
        XCTAssertTrue((1...later.months.count).contains(later.activeMonthNumber))
    }

    func testInvalidDatesAndCoordinatesThrowWithoutInventingReturnCharts() throws {
        let birth = try date("1976-12-26T10:55:00Z")
        XCTAssertThrowsError(try report(at: birth.addingTimeInterval(-1)))
        XCTAssertThrowsError(try TithiPravesha.calculate(birthDate: birth, latitude: .nan,
            longitude: longitude, referenceDate: birth))
        XCTAssertThrowsError(try TithiPravesha.calculate(birthDate: birth, latitude: 90,
            longitude: longitude, referenceDate: birth))
        XCTAssertThrowsError(try TithiPravesha.calculate(birthDate: birth, latitude: latitude,
            longitude: 181, referenceDate: birth))
        XCTAssertThrowsError(try TithiPravesha.calculate(birthDate: birth, latitude: latitude,
            longitude: longitude, referenceDate: Date(timeIntervalSince1970: .infinity)))
    }
}
