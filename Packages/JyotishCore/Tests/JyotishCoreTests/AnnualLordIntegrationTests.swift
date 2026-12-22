import Foundation
import XCTest
@testable import JyotishCore

final class AnnualLordIntegrationTests: XCTestCase {
    private func referenceAnnual() throws -> AnnualResult {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Annual.calculate(
            birthDate: birth, latitude: 45.45, longitude: 16 + 22.0 / 60,
            year: 2026, birthTimeZone: TimeZone(identifier: "Europe/Zagreb")!,
            tajikaConvention: .longitudeBothOrbs, muddaYearConvention: .fixedGregorianYear,
            sahamsConvention: .tajikaSripati, nodeConvention: .meanTropicalTrueAyanamsa,
            timeConvention: .historical2019Forecast, varsheshwaraConvention: .signAspect
        )
    }

    private func months(_ annual: AnnualResult, withContext: Bool = true) throws -> [MasaResult] {
        try Annual.masa(
            natalSunLongitude: XCTUnwrap(annual.chart.positions["Sunce"]?.longitude),
            annualJulianDay: annual.chart.julianDay, latitude: 45.45, longitude: 16 + 22.0 / 60,
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast,
            annualContext: withContext ? annual : nil
        )
    }

    func testAnnualContextProducesSixReferenceLordsAndFullMunthaPositions() throws {
        let annual = try referenceAnnual()
        let result = try months(annual)
        XCTAssertEqual(result.count, 12)
        XCTAssertEqual(annual.munthaSignIndex, 1)
        XCTAssertEqual(annual.munthaLord, "Venera")
        for (index, month) in result.enumerated() {
            let election = try XCTUnwrap(month.monthLord)
            XCTAssertEqual(election.candidates.first?.planet, Astro.signLords[annual.chart.ascendantSign])
            XCTAssertEqual(election.winner?.bala.total, election.candidates.filter(\.aspectsAscendant).map { $0.bala.total }.max())
            let longitude = try XCTUnwrap(month.munthaLongitude)
            XCTAssertEqual(longitude, Astro.normalize(annual.munthaLongitude + 2.5 * Double(index)), accuracy: 1e-10)
            XCTAssertEqual(month.munthaLord, Astro.signLords[Int(longitude / 30)])
        }
        XCTAssertEqual(result.first?.munthaLongitude, annual.munthaLongitude)
    }

    func testMissingAnnualContextDoesNotInventMonthlyLordsOrMuntha() throws {
        let result = try months(referenceAnnual(), withContext: false)
        XCTAssertEqual(result.count, 12)
        XCTAssertTrue(result.allSatisfy { $0.monthLord == nil && $0.munthaLongitude == nil && $0.munthaLord == nil })
    }

    func testMismatchedAnnualContextIsRejected() throws {
        let annual = try referenceAnnual()
        let sun = try XCTUnwrap(annual.chart.positions["Sunce"]?.longitude)
        XCTAssertThrowsError(try Annual.masa(
            natalSunLongitude: sun, annualJulianDay: annual.chart.julianDay + 1,
            latitude: 45.45, longitude: 16 + 22.0 / 60,
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast,
            annualContext: annual
        ))
        XCTAssertThrowsError(try Annual.masa(
            natalSunLongitude: sun + 1, annualJulianDay: annual.chart.julianDay,
            latitude: 45.45, longitude: 16 + 22.0 / 60,
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast,
            annualContext: annual
        ))
        XCTAssertThrowsError(try Annual.masa(
            natalSunLongitude: sun, annualJulianDay: annual.chart.julianDay,
            latitude: 45.45, longitude: 16 + 22.0 / 60, annualContext: annual
        ))
    }

    func testMonthlyMunthaKeepsAdvancingAcrossASignBoundary() throws {
        let annual = try referenceAnnual()
        let result = try months(annual)
        XCTAssertEqual(Int(try XCTUnwrap(result[0].munthaLongitude) / 30), 1)
        XCTAssertEqual(Int(try XCTUnwrap(result[6].munthaLongitude) / 30), 2)
        for (previous, next) in zip(result, result.dropFirst()) {
            XCTAssertGreaterThan(Astro.signedDifference(
                try XCTUnwrap(next.munthaLongitude) - XCTUnwrap(previous.munthaLongitude)
            ), 0)
        }
    }
}
