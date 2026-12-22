import Foundation
import XCTest
@testable import JyotishCore

final class MunthaTests: XCTestCase {
    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }

    private func angle(_ sign: Int, _ degree: Int, _ minute: Int, _ second: Int) -> Double {
        Double(sign * 30 + degree) + Double(minute) / 60 + Double(second) / 3600
    }

    func testAnnualMunthaPreservesNatalDegreeAndCompletedYearCount() throws {
        let natal = angle(11, 16, 30, 55)
        XCTAssertEqual(try Muntha.annualLongitude(natalAscendant: natal, completedYears: 0), natal, accuracy: 1e-12)
        XCTAssertEqual(try Muntha.annualLongitude(natalAscendant: natal, completedYears: 50), angle(1, 16, 30, 55), accuracy: 1e-12)
        XCTAssertEqual(try Muntha.annualLongitude(natalAscendant: natal, completedYears: 51), angle(2, 16, 30, 55), accuracy: 1e-12)
        XCTAssertEqual(try Muntha.annualLongitude(natalAscendant: natal, completedYears: 12), natal, accuracy: 1e-12)
        XCTAssertEqual(try Muntha.annualLongitude(natalAscendant: 359.9, completedYears: 1), 29.9, accuracy: 1e-12)
        XCTAssertEqual(try Muntha.annualLongitude(natalAscendant: natal, completedYears: Int.max),
                       Astro.normalize(natal + Double(Int.max % 12) * 30), accuracy: 1e-12)
    }

    func testTwelveEqualAngularSteps() throws {
        for month in 0...12 {
            XCTAssertEqual(try Muntha.monthlyLongitude(annualLongitude: 47, completedMonths: month),
                           47 + Double(month * 150) / 60)
        }
    }

    func testMonthlyPositionsAcrossAllSolarEntries() throws {
        let birth = try date("2002-02-01T04:30:00Z")
        let annual = try Annual.calculate(birthDate: birth, latitude: 45, longitude: 16, year: 2026)
        let months = try Annual.masa(natalSunLongitude: annual.chart.positions["Sunce"]!.longitude,
            annualJulianDay: annual.chart.julianDay, latitude: 45, longitude: 16, annualContext: annual)
        XCTAssertEqual(months.count, 12)
        for (a,b) in zip(months, months.dropFirst()) {
            XCTAssertEqual(Astro.normalize(b.munthaLongitude! - a.munthaLongitude!), 2.5, accuracy: 1e-10)
            XCTAssertGreaterThan(b.returnDate, a.returnDate)
        }
    }

    func testProgressionCrossesSignsAndZero() throws {
        XCTAssertEqual(try Muntha.monthlyLongitude(annualLongitude: 350, completedMonths: 4), 0)
        XCTAssertEqual(try Muntha.monthlyLongitude(annualLongitude: 29, completedMonths: 1), 31.5)
        XCTAssertEqual(try Muntha.monthlyLongitude(annualLongitude: 350, completedMonths: 12), 20)
    }

    func testInvalidInputsThrow() throws {
        XCTAssertThrowsError(try Muntha.annualLongitude(natalAscendant: .nan, completedYears: 50))
        XCTAssertThrowsError(try Muntha.annualLongitude(natalAscendant: 30, completedYears: -1))
        XCTAssertThrowsError(try Muntha.monthlyLongitude(annualLongitude: .infinity, completedMonths: 0))
        for month in [-1, 13, Int.max] {
            XCTAssertThrowsError(try Muntha.monthlyLongitude(annualLongitude: 0, completedMonths: month))
        }
    }
}
