import XCTest
@testable import JyotishCore

final class SahamaAnalysisIntegrationTests: XCTestCase {
    private func context(ascendant: Double = 250, rotation: Double = 0) -> SahamaChartContext {
        let names = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        let longitudes = [128.1666666667, 192.1666666667, 100, 220, 200, 150, 310]
        let positions = Dictionary(uniqueKeysWithValues: zip(names, longitudes).map {
            ($0.0, PlanetPosition(name: $0.0, longitude: $0.1 + rotation, speed: 1))
        })
        return SahamaChartContext(chart: Chart(julianDay: 2451545,
            ascendantLongitude: ascendant, positions: positions), isDay: true,
            latitude: 45.45, longitude: 16.366666667,
            houseCusps: (0..<12).map { Astro.normalize(ascendant + Double($0 * 30)) })
    }

    func testEveryCatalogRowHasNumericPositionsStrengthAndSameColumnMeaning() throws {
        let c = context()
        let report = try SahamaAnalysisEngine.analyze(context: c, natalContext: c,
                                                     calculateTiming: false)
        XCTAssertEqual(report.rows.count, 376)
        XCTAssertEqual(report.rows.filter { $0.calculation.definition.category == .classical }.count, 75)
        for row in report.rows {
            let longitude = try XCTUnwrap(row.calculation.longitude, row.id)
            XCTAssertTrue((0..<360).contains(longitude), row.id)
            XCTAssertNil(row.analysisError, row.id)
            XCTAssertNotNil(row.house, row.id)
            XCTAssertNotNil(row.nakshatra, row.id)
            XCTAssertNotNil(row.pada, row.id)
            XCTAssertNotNil(row.strength?.panchavargiya, row.id)
            XCTAssertNotNil(row.natalStrength?.panchavargiya, row.id)
            XCTAssertEqual(row.aspects.count, 7, row.id)
            XCTAssertEqual(row.calculation.definition.croatianMeaning.split(separator: " ").count, 1, row.id)
            XCTAssertNotNil(row.manifestation, row.id)
            if !row.calculation.permitsStrictAssessment { XCTAssertNil(row.strictManifestation, row.id) }
        }
    }

    func testAnnualCoordinatesRemainFixedInsideMonthlyChartAndTransitsKeepAllSixDomains() throws {
        let natal = context(ascendant: 10)
        let annual = try SahamaAnalysisEngine.analyze(context: context(), natalContext: natal,
            includeDerived: false, calculateTiming: false)
        let monthly = try SahamaAnalysisEngine.analyze(context: context(ascendant: 80, rotation: 17),
            natalContext: natal, frame: .monthly, annualReport: annual,
            includeDerived: false, calculateTiming: false)
        XCTAssertEqual(monthly.fixedAnnualRows.count, 75)
        for row in monthly.rows {
            let fixed = try XCTUnwrap(monthly.fixedAnnualRows.first { $0.id == row.id })
            let source = try XCTUnwrap(annual.rows.first { $0.id == row.id })
            XCTAssertEqual(fixed.calculation.longitude, source.calculation.longitude, row.id)
            XCTAssertEqual(fixed.lord, source.lord, row.id)
            XCTAssertTrue(fixed.transitTargets.contains { $0.kind == .annualSahama }, row.id)
            XCTAssertEqual(Set(row.transitTargets.map(\.kind)), Set(SahamaTransitTargetKind.allCases), row.id)
        }
    }

    func testMissingNatalDataRemainsMissingAndDoesNotInventWeakNatalPotential() throws {
        let report = try SahamaAnalysisEngine.analyze(context: context(), includeDerived: false,
                                                     calculateTiming: false)
        for row in report.rows {
            XCTAssertNil(row.natalLongitude)
            XCTAssertNil(row.natalStrength)
            XCTAssertNil(row.manifestation?.natalStrength)
            XCTAssertFalse(row.transitTargets.contains { $0.kind == .natalSahama })
        }
    }

    func testExplicitSwissSripatiSupportsExistingPolarNatalGeometry() throws {
        let jd = 2460310.5
        let cusps = try Ephemeris.sripatiCuspsWithSwissGeometry(julianDay: jd,
            latitude: 70, longitude: 20, timeConvention: .parasharaLight2000)
        XCTAssertEqual(cusps.count, 12)
        XCTAssertTrue(cusps.allSatisfy { $0.isFinite && (0..<360).contains($0) })
    }
}
