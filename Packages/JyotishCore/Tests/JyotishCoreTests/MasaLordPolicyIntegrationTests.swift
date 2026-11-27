import Foundation
import XCTest
@testable import JyotishCore

/// Public-path integration checks. The separately transcribed twelve PL9 ML
/// labels are checked in the external report tests, not manufactured here.
final class MasaLordPolicyIntegrationTests: XCTestCase {
    private let latitude = 45.45
    private let longitude = 16 + 22.0 / 60

    private func annual(_ convention: VarsheshwaraConvention) throws -> AnnualResult {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Annual.calculate(
            birthDate: birth, latitude: latitude, longitude: longitude, year: 2026,
            birthTimeZone: try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb")),
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast,
            varsheshwaraConvention: convention, panchavargiyaConvention: .tajika
        )
    }

    private func months(_ annual: AnnualResult) throws -> [MasaResult] {
        try Annual.masa(
            natalSunLongitude: XCTUnwrap(annual.chart.positions["Sunce"]?.longitude),
            annualJulianDay: annual.chart.julianDay, latitude: latitude, longitude: longitude,
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast,
            annualContext: annual
        )
    }

    func testPLMonthlyCandidatesUseFiveRolesAndEachMonthsActualStrengths() throws {
        let source = try annual(.parasharaLight)
        let reports = try months(source)
        XCTAssertEqual(reports.count, 12)
        let roles: Set<String> = [
            "Janma Lagna Pati", "Muntha Pati", "Masa Lagna Pati",
            "Dina-Ratri Pati", "Tri-Rashi Pati"
        ]
        for month in reports {
            let election = try XCTUnwrap(month.monthLord)
            XCTAssertEqual(election.candidates.count, 5)
            XCTAssertEqual(Set(election.candidates.map(\.role)), roles)
            XCTAssertFalse(election.candidates.contains(where: { $0.role == "Varshesha" }))
            let isDay = try Ephemeris.isDaytime(julianDay: month.chart.julianDay, latitude: latitude,
                                                 longitude: longitude, timeConvention: .historical2019Forecast)
            let strengths = try PlanetaryStrength.calculate(chart: month.chart, isDaytime: isDay)
            for candidate in election.candidates {
                let strength = try XCTUnwrap(strengths.first(where: { $0.planet == candidate.planet }))
                XCTAssertEqual(candidate.bala, strength.panchavargiya)
                // The candidate table rounds this same value to 2 decimals;
                // it must not retain a stale annual or legacy score.
                XCTAssertEqual(candidate.strengthScore, strength.panchavargiya.total, accuracy: 0.005 + 1e-9)
                let planet = try XCTUnwrap(month.chart.positions[candidate.planet])
                XCTAssertEqual(candidate.aspectsAscendant,
                               Tajika.aspect(signA: planet.signIndex, signB: month.chart.ascendantSign) != nil)
            }
        }
    }

    func testFirstMonthUsesTheAnnualChartPolicyWithoutChangingItsStrengthMatrix() throws {
        let source = try annual(.parasharaLight)
        let first = try XCTUnwrap(months(source).first)
        XCTAssertEqual(first.returnDate, source.returnDate)
        XCTAssertEqual(first.chart.positions, source.chart.positions)
        let election = try XCTUnwrap(first.monthLord)
        XCTAssertEqual(election.winner?.planet, source.varsheshwara.winner?.planet)
        for monthly in election.candidates {
            let annualRole = monthly.role == "Masa Lagna Pati" ? "Varsha Lagna Pati" : monthly.role
            let yearly = try XCTUnwrap(source.varsheshwara.candidates.first(where: { $0.role == annualRole }))
            XCTAssertEqual(monthly.planet, yearly.planet)
            XCTAssertEqual(monthly.bala, yearly.bala)
            XCTAssertEqual(monthly.strengthScore, yearly.strengthScore)
            XCTAssertEqual(monthly.aspectsAscendant, yearly.aspectsAscendant)
        }
    }

    func testLegacyAndPLMonthlyPoliciesRemainSeparateWithoutChangingTheirCharts() throws {
        let legacyAnnual = try annual(.signAspect)
        let plAnnual = try annual(.parasharaLight)
        let legacy = try months(legacyAnnual)
        let pl = try months(plAnnual)
        XCTAssertEqual(legacy.count, 12)
        XCTAssertEqual(pl.count, 12)
        for (original, reference) in zip(legacy, pl) {
            XCTAssertEqual(original.returnDate, reference.returnDate)
            XCTAssertEqual(original.chart.positions, reference.chart.positions)
            XCTAssertEqual(original.munthaLongitude, reference.munthaLongitude)
            XCTAssertEqual(original.monthLord?.candidates.count, 6)
            XCTAssertEqual(reference.monthLord?.candidates.count, 5)
        }
        let august = pl[8]
        let candidates = try XCTUnwrap(august.monthLord).candidates
        let moon = try XCTUnwrap(candidates.first(where: { $0.planet == "Mjesec" }))
        // PL eligibility excludes the Moon; its actual sign aspect and Bala
        // remain intact for an honest candidate display.
        XCTAssertTrue(moon.aspectsAscendant)
        XCTAssertNotEqual(august.monthLord?.winner?.planet, "Mjesec")
        XCTAssertEqual(legacy[8].monthLord?.winner?.planet, "Mjesec")
        let winner = try XCTUnwrap(august.monthLord?.winner)
        XCTAssertGreaterThan(moon.bala.total, winner.bala.total)
    }

    func testHistoricalAnnualOrbPolicyDoesNotIntroduceAMonthlyOrbGate() throws {
        let historical = try annual(.legacyOrb)
        let reports = try months(historical)
        XCTAssertEqual(reports.count, 12)
        for month in reports {
            let muntha = try XCTUnwrap(month.munthaLongitude)
            let day = try Ephemeris.isDaytime(julianDay: month.chart.julianDay, latitude: latitude,
                                                longitude: longitude, timeConvention: .historical2019Forecast)
            // Before the PL policy was added, the monthly API used sign
            // qualification even when its annual context used legacy orbs.
            // Preserve that boundary instead of leaking the yearly rule.
            let historicalMonthly = try MasaLord.calculate(
                natalAscendantSign: Int(historical.natalAscendantLongitude / 30),
                annualLord: historical.varsheshwara.winner?.planet,
                munthaSign: Int(muntha / 30), chart: month.chart, isDaytime: day,
                panchavargiyaConvention: historical.panchavargiyaConvention
            )
            XCTAssertEqual(month.monthLord, historicalMonthly, "Month \(month.monthNumber)")
        }
    }
}
