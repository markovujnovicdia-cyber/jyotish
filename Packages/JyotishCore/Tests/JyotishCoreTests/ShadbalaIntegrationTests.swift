import Foundation
import XCTest
@testable import JyotishCore

/// Integration checks on additional charts and service boundaries. External
/// component/value comparisons belong to the separate PL9 reference tests.
final class ShadbalaIntegrationTests: XCTestCase {
    private func date(_ text: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: text))
    }

    private func chart(_ timestamp: String, latitude: Double, longitude: Double,
                       timeConvention: EphemerisTimeConvention = .historical2019Forecast) throws -> Chart {
        try Ephemeris.chart(date: date(timestamp), latitude: latitude, longitude: longitude,
                              nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: timeConvention)
    }

    private func snapshot(_ timestamp: String, latitude: Double, longitude: Double,
                          timeConvention: EphemerisTimeConvention = .historical2019Forecast) throws -> [ShadbalaRow] {
        let source = try chart(timestamp, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
        return try Shadbala.calculate(chart: source, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
    }

    func testAdditionalChartsCalculateIndependentRatiosAndRankTheirPrintedTiers() throws {
        let delhi = try snapshot("2001-08-17T18:42:00Z", latitude: 28.6139, longitude: 77.209)
        let tokyo = try snapshot("2011-03-11T05:46:00Z", latitude: 35.6762, longitude: 139.65)
        for rows in [delhi, tokyo] {
            XCTAssertEqual(rows.map(\.planet), Shadbala.planets)
            XCTAssertEqual(Set(rows.map(\.rank)), Set(1...7))
            XCTAssertTrue(rows.allSatisfy { $0.total.isFinite && $0.requiredRatio.isFinite })
            let ranked = rows.sorted { $0.rank < $1.rank }
            for (stronger, weaker) in zip(ranked, ranked.dropFirst()) {
                // The SB printed-page order compares two-decimal ratios.
                // Ratios in one printed tier may have the opposite exact
                // order after the source's selection-sort swaps.
                let strongerTier = (stronger.requiredRatio * 100).rounded() / 100
                let weakerTier = (weaker.requiredRatio * 100).rounded() / 100
                XCTAssertGreaterThanOrEqual(strongerTier, weakerTier)
            }
        }
        // Both inputs are independent of the uploaded natal fixture. A
        // previously computed or hardcoded seven-planet report cannot stand
        // in for either new chart.
        XCTAssertTrue(zip(delhi, tokyo).allSatisfy { abs($0.requiredRatio - $1.requiredRatio) > 1e-6 })
        XCTAssertTrue(zip(delhi, tokyo).contains { $0.rank != $1.rank })
    }

    func testGeographicChangeRecalculatesDirectionalAndTimeContributions() throws {
        let instant = "1976-12-26T10:55:00Z"
        let sisak = try snapshot(instant, latitude: 45.45, longitude: 16 + 22.0 / 60)
        let newYork = try snapshot(instant, latitude: 40.7128, longitude: -74.006)
        // Planetary longitudes at one absolute instant are geocentric, but
        // the local meridian, sunrise and solar time are location dependent.
        XCTAssertTrue(zip(sisak, newYork).allSatisfy { abs($0.dig - $1.dig) > 1e-6 })
        XCTAssertTrue(zip(sisak, newYork).contains { abs($0.kaala - $1.kaala) > 1e-6 })
        XCTAssertTrue(zip(sisak, newYork).allSatisfy { abs($0.requiredRatio - $1.requiredRatio) > 1e-6 })
        XCTAssertEqual(sisak.map(\.chesta), newYork.map(\.chesta))
    }

    func testAlternatingEphemerisTimeConventionsCannotLeakAcrossReports() throws {
        let timestamp = "2026-12-27T06:43:23Z"
        let latitude = 45.45, longitude = 16 + 22.0 / 60
        let historical = try snapshot(timestamp, latitude: latitude, longitude: longitude,
                                         timeConvention: .historical2019Forecast)
        let current = try snapshot(timestamp, latitude: latitude, longitude: longitude,
                                      timeConvention: .currentSwiss)
        let historicalAgain = try snapshot(timestamp, latitude: latitude, longitude: longitude,
                                              timeConvention: .historical2019Forecast)
        let currentAgain = try snapshot(timestamp, latitude: latitude, longitude: longitude,
                                           timeConvention: .currentSwiss)
        XCTAssertEqual(historical, historicalAgain)
        XCTAssertEqual(current, currentAgain)
        XCTAssertNotEqual(historical, current)
    }

    func testPlanetaryWarIsSignedMetadataAndDoesNotChangeTheSixComponentTotal() throws {
        // Actual geocentric conjunctions, independently selected without
        // replacing any chart positions: Jupiter/Saturn are 0.019° apart
        // in May 2000; Jupiter/Venus are 0.600° apart in February 2010.
        let cases = [
            ("2000-05-28T12:00:00Z", "Jupiter", "Saturn"),
            ("2010-02-16T12:00:00Z", "Venera", "Jupiter")
        ]
        for (timestamp, winner, loser) in cases {
            let rows = try snapshot(timestamp, latitude: 45.45, longitude: 16 + 22.0 / 60)
            XCTAssertEqual(rows.count, 7)
            let winning = try XCTUnwrap(rows.first(where: { $0.planet == winner }))
            let losing = try XCTUnwrap(rows.first(where: { $0.planet == loser }))
            XCTAssertGreaterThan(winning.kaalaDetails.yuddha, 0)
            XCTAssertLessThan(losing.kaalaDetails.yuddha, 0)
            XCTAssertEqual(winning.kaalaDetails.yuddha, -losing.kaalaDetails.yuddha, accuracy: 1e-9)
            // This source rule uses the unadjusted full totals' difference.
            // Adding metadata into either Kaala or total would change that
            // difference, so this guards against counting the war twice.
            XCTAssertEqual(winning.kaalaDetails.yuddha, abs(winning.total - losing.total), accuracy: 1e-9)
            for row in rows where row.planet != winner && row.planet != loser {
                XCTAssertEqual(row.kaalaDetails.yuddha, 0, row.planet)
            }
        }
    }

    func testUnsupportedPolarDayDoesNotBecomeZeroScores() throws {
        let polar = try chart("1976-12-26T10:55:00Z", latitude: 80, longitude: 20)
        XCTAssertThrowsError(try Shadbala.calculate(chart: polar, latitude: 80, longitude: 20))
    }

    func testMalformedPublicInputThrowsBeforeProducingAnyReport() throws {
        let source = try chart("1976-12-26T10:55:00Z", latitude: 45.45, longitude: 16 + 22.0 / 60)
        var incomplete = source.positions
        incomplete.removeValue(forKey: "Jupiter")
        let missing = Chart(julianDay: source.julianDay, ascendantLongitude: source.ascendantLongitude, positions: incomplete)
        XCTAssertThrowsError(try Shadbala.calculate(chart: missing, latitude: 45.45, longitude: 16 + 22.0 / 60))
        var invalid = source.positions
        invalid["Rahu"] = PlanetPosition(name: "Rahu", longitude: .nan, speed: -0.05)
        let invalidNode = Chart(julianDay: source.julianDay, ascendantLongitude: source.ascendantLongitude, positions: invalid)
        XCTAssertThrowsError(try Shadbala.calculate(chart: invalidNode, latitude: 45.45, longitude: 16 + 22.0 / 60))
        XCTAssertThrowsError(try Shadbala.calculate(chart: source, latitude: .infinity, longitude: 16 + 22.0 / 60))
        XCTAssertThrowsError(try Shadbala.calculate(chart: source, latitude: 45.45, longitude: 181))
    }
}
