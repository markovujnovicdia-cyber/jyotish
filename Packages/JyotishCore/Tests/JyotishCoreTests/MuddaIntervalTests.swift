import Foundation
import XCTest
@testable import JyotishCore

final class MuddaIntervalTests: XCTestCase {
    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }

    private func chart() throws -> (AnnualResult, Chart) {
        let birth = try date("1976-12-26T10:55:00Z")
        let natal = try Ephemeris.chart(date: birth, latitude: 45.45, longitude: 16.0 + 22.0 / 60.0)
        let annual = try Annual.calculate(birthDate: birth, latitude: 45.45, longitude: 16.0 + 22.0 / 60.0,
                                         year: 2026, birthTimeZone: TimeZone(identifier: "Europe/Zagreb")!)
        return (annual, natal)
    }

    func testInitialBalanceUsesActualTime() throws {
        let (annual, natal) = try chart()
        let fraction = try Dasha.lunarTimeFraction(chart: natal)
        let first = try XCTUnwrap(try Dasha.historicalMudda(natal: natal, annual: annual).first)
        let duration = annual.nextReturnDate.timeIntervalSince(annual.returnDate)
        XCTAssertEqual(first.end.timeIntervalSince(first.start) / duration,
            (1 - fraction) * Dasha.lordYears[first.lord]! / 120, accuracy: 1e-10)
    }

    func testEveryChildStaysWithinItsVisibleParent() throws {
        let (annual, natal) = try chart()
        let fraction = try Dasha.lunarTimeFraction(chart: natal)
        for p in try Dasha.historicalMudda(natal: natal, annual: annual) {
            let parts = try Dasha.muddaSubperiods(parent: p, annualStart: annual.returnDate,
                annualEnd: annual.nextReturnDate, elapsedFraction: fraction)
            XCTAssertEqual(try XCTUnwrap(parts.first).start.timeIntervalSince(p.start), 0, accuracy: 1e-5)
            XCTAssertEqual(try XCTUnwrap(parts.last).end.timeIntervalSince(p.end), 0, accuracy: 1e-5)
            for (a,b) in zip(parts, parts.dropFirst()) { XCTAssertEqual(a.end, b.start) }
            XCTAssertTrue(parts.allSatisfy { $0.start >= p.start && $0.end <= p.end && $0.end > $0.start })
        }
    }

    func testAllNineWeights() throws {
        let start = Date(timeIntervalSince1970: 0)
        let end = start.addingTimeInterval(360 * 86400)
        let periods = try Dasha.mudda(natalMoonLongitude: 0, completedYears: 29, start: start, end: end, elapsedFraction: 0)
        XCTAssertEqual(periods.count, 9)
        let weights = Dictionary(uniqueKeysWithValues: zip(Dasha.muddaLordOrder, [4,8,5,7,10,6,9,5,6]))
        for p in periods {
            let parts = try Dasha.muddaSubperiods(parent: p, annualStart: start, annualEnd: end, elapsedFraction: 0)
            XCTAssertEqual(parts.count, 9)
            for child in parts {
                XCTAssertEqual(child.end.timeIntervalSince(child.start) / p.end.timeIntervalSince(p.start),
                    Double(weights[child.lord]!) / 60, accuracy: 1e-10)
            }
        }
    }

    func testInvalidMuddaSubperiodInputThrows() throws {
        let start = try date("2026-01-01T00:00:00Z")
        XCTAssertThrowsError(try Dasha.muddaSubperiods(
            parent: DashaPeriod(lord: "Unknown", start: start, end: start.addingTimeInterval(100)),
            annualStart: start, annualEnd: start.addingTimeInterval(1000), elapsedFraction: 0))
        XCTAssertThrowsError(try Dasha.muddaSubperiods(
            parent: DashaPeriod(lord: "Sunce", start: start, end: start.addingTimeInterval(100)),
            annualStart: start, annualEnd: start.addingTimeInterval(1000), elapsedFraction: .nan))
    }
}
