import Foundation
import XCTest
@testable import JyotishCore

final class VimshottariCycleTests: XCTestCase {
    private let birth = Date(timeIntervalSince1970: 946684800)
    private var quarterNakshatra: Double { Nakshatra.arc / 4 }

    func testJulianYearAndQuarterTimeBalanceCoverFull120YearCycle() throws {
        let periods = try Dasha.mahadashas(moonLongitude: quarterNakshatra, birthDate: birth, elapsedFraction: 0.25,
                                           yearConvention: .julian)
        XCTAssertGreaterThanOrEqual(periods.count, 9)
        XCTAssertEqual(Array(periods.prefix(9)).map(\.lord), Dasha.lordOrder)
        let first = try XCTUnwrap(periods.first)
        XCTAssertEqual(first.start.timeIntervalSince(birth), -7 * 0.25 * 365.25 * 86400,
                       accuracy: 0.00001)
        XCTAssertEqual(first.end.timeIntervalSince(birth), 7 * 0.75 * 365.25 * 86400,
                       accuracy: 0.00001)
        XCTAssertEqual(periods[8].end.timeIntervalSince(first.start), 120 * 365.25 * 86400,
                       accuracy: 0.00001)
        for (left, right) in zip(periods, periods.dropFirst()) {
            XCTAssertEqual(left.end, right.start)
        }
        XCTAssertTrue(periods.allSatisfy { $0.end > $0.start })
    }

    func testCurrentFiveLevelsUseTheSelectedYearAtChangedBoundary() throws {
        let julian = try Dasha.mahadashas(moonLongitude: quarterNakshatra, birthDate: birth, elapsedFraction: 0.25)
        let reference = julian[0].end.addingTimeInterval(-60)
        let atBoundary = try Dasha.currentFiveLevels(moonLongitude: quarterNakshatra, birthDate: birth, elapsedFraction: 0.25, at: julian[0].end)
        let julianLevels = try Dasha.currentFiveLevels(moonLongitude: quarterNakshatra,
                                                      birthDate: birth, elapsedFraction: 0.25, at: reference,
                                                      yearConvention: .julian)
        XCTAssertEqual(atBoundary.first?.lord, "Venera")
        XCTAssertEqual(julianLevels.first?.lord, "Ketu")
        XCTAssertEqual(julianLevels.count, 5)
        XCTAssertTrue(julianLevels.allSatisfy { $0.contains(reference) })
        var parent = try Dasha.current(in: julian, at: reference)
        XCTAssertEqual(julianLevels[0], parent)
        for actual in julianLevels.dropFirst() {
            parent = try Dasha.current(in: Dasha.subperiods(parent: parent), at: reference)
            XCTAssertEqual(actual, parent)
        }
    }

    func testSelectedYearExtendsHorizonBeyondFirstCycle() throws {
        let reference = birth.addingTimeInterval(241 * 365.25 * 86400)
        let levels = try Dasha.currentFiveLevels(moonLongitude: quarterNakshatra,
                                                birthDate: birth, elapsedFraction: 0.25, at: reference,
                                                yearConvention: .julian)
        let longSequence = try Dasha.mahadashas(moonLongitude: quarterNakshatra, birthDate: birth, elapsedFraction: 0.25,
                                               yearsToCover: 242, yearConvention: .julian)
        XCTAssertEqual(levels.first, try Dasha.current(in: longSequence, at: reference))
        XCTAssertTrue(levels.allSatisfy { $0.contains(reference) })
    }

    func testCivilYearLength() {
        XCTAssertEqual(Dasha.daysPerYear, 365.25)
    }

    func testJulianSelectionRetainsInputValidation() throws {
        XCTAssertThrowsError(try Dasha.mahadashas(moonLongitude: .nan, birthDate: birth, elapsedFraction: 0,
                                                  yearConvention: .julian))
        XCTAssertThrowsError(try Dasha.mahadashas(moonLongitude: 0, birthDate: birth, elapsedFraction: 0,
                                                  yearsToCover: 0, yearConvention: .julian))
        XCTAssertThrowsError(try Dasha.mahadashas(moonLongitude: 0, birthDate: birth, elapsedFraction: 0,
                                                  yearsToCover: 10_001, yearConvention: .julian))
        XCTAssertThrowsError(try Dasha.currentFiveLevels(moonLongitude: 0, birthDate: birth, elapsedFraction: 0,
                                                        at: Date(timeIntervalSince1970: .infinity),
                                                        yearConvention: .julian))
    }
}
