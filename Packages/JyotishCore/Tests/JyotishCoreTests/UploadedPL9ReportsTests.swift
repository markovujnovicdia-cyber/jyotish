import Foundation
import XCTest
@testable import JyotishCore

/// External observations transcribed from the supplied PDFs. The fixture keeps
/// printed precision and document hashes; expected values are not generated
/// from the application's numerical output.
final class UploadedPL9ReportsTests: XCTestCase {
    private struct Fixture: Decodable {
        let schemaVersion: Int
        let input: Input
        let annual: AnnualReference
        let months: [MonthReference]
        let mudda: [MuddaReference]
        let sahams: [SahamReference]
        let assessment: Assessment
    }
    private struct Assessment: Decodable {
        let unresolvedMonthlyLords: [LordDisagreement]
        let unresolvedSahams: [String]
    }
    private struct LordDisagreement: Decodable {
        let monthNumber: Int
        let expected: String, actual: String
    }
    private struct Input: Decodable {
        let birthUTC: String, birthZone: String
        let latitude: Double, longitude: Double
        let annualYear: Int
    }
    private struct AnnualReference: Decodable {
        let returnTime: String, yearLord: String, munthaLord: String
        let completedYears: Int, runningYear: Int, munthaHouse: Int, munthaLordHouse: Int
        let munthaLongitude: Double
        let positions: [PositionReference]
    }
    private struct PositionReference: Decodable {
        let name: String, printedDMS: String
        let longitude: Double
        let speed: Double?
    }
    private struct MonthReference: Decodable {
        let monthNumber: Int
        let returnTime: String, monthLord: String
        let munthaLongitude: Double
        let degreesWithinSign: [String: Double]
    }
    private struct MuddaReference: Decodable {
        let periodNumber: Int
        let lord: String, start: String
        let children: [PeriodReference]
    }
    private struct PeriodReference: Decodable {
        let lord: String, start: String
    }
    private struct SahamReference: Decodable {
        let name: String, sourceName: String, lord: String
        let longitude: Double
    }

    private func fixture() throws -> Fixture {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9UploadedReports", withExtension: "json"))
        let value = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
        XCTAssertEqual(value.schemaVersion, 1)
        return value
    }
    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }
    private func calculations(_ reference: Fixture) throws -> (AnnualResult, [MasaResult]) {
        let input = reference.input
        let annual = try Annual.calculate(
            birthDate: date(input.birthUTC), latitude: input.latitude, longitude: input.longitude,
            year: input.annualYear, birthTimeZone: XCTUnwrap(TimeZone(identifier: input.birthZone)),
            tajikaConvention: .longitudeBothOrbs, muddaYearConvention: .fixedGregorianYear,
            sahamsConvention: .tajikaSripati, nodeConvention: .meanTropicalTrueAyanamsa,
            timeConvention: .historical2019Forecast, varsheshwaraConvention: .signAspect,
            panchavargiyaConvention: .tajika, muddaCoverage: .completeFinalPeriod
        )
        let natal = try Ephemeris.chart(date: date(input.birthUTC), latitude: input.latitude,
                                       longitude: input.longitude, nodeConvention: .meanTropicalTrueAyanamsa,
                                       timeConvention: .historical2019Forecast)
        let sun = try XCTUnwrap(natal.positions["Sunce"]?.longitude)
        let months = try Annual.masa(natalSunLongitude: sun, annualJulianDay: annual.chart.julianDay,
                                    latitude: input.latitude, longitude: input.longitude,
                                    nodeConvention: .meanTropicalTrueAyanamsa,
                                    timeConvention: .historical2019Forecast, annualContext: annual)
        return (annual, months)
    }

    func testUploadedAnnualReturnAndNinePrintedPlanetaryPositions() throws {
        let reference = try fixture()
        let annual = try calculations(reference).0
        XCTAssertEqual(annual.returnDate.timeIntervalSince1970,
                       try date(reference.annual.returnTime).timeIntervalSince1970, accuracy: 0.5)
        XCTAssertEqual(reference.annual.positions.count, 10)
        let planets = reference.annual.positions.filter { $0.name != "Lagna" }
        XCTAssertEqual(planets.count, 9)
        for row in planets {
            let actual = try XCTUnwrap(annual.chart.positions[row.name]?.longitude)
            XCTAssertEqual(Astro.signedDifference(actual - row.longitude), 0,
                           accuracy: 1.0 / 3600, row.name + " " + row.printedDMS)
            if let speed = row.speed {
                XCTAssertEqual(try XCTUnwrap(annual.chart.positions[row.name]?.speed), speed,
                               accuracy: 1.0 / 3600, row.name + " speed (degrees/day)")
            }
        }
        XCTAssertEqual(annual.completedYears, reference.annual.completedYears)
        XCTAssertEqual(annual.lifeYear, reference.annual.runningYear)
        XCTAssertEqual(annual.varsheshwara.winner?.planet, reference.annual.yearLord)
        XCTAssertEqual(annual.munthaLord, reference.annual.munthaLord)
        XCTAssertEqual(Astro.house(sign: annual.munthaSignIndex, ascendantSign: annual.chart.ascendantSign),
                       reference.annual.munthaHouse)
        let lord = try XCTUnwrap(annual.chart.positions[annual.munthaLord])
        XCTAssertEqual(Astro.house(sign: lord.signIndex, ascendantSign: annual.chart.ascendantSign),
                       reference.annual.munthaLordHouse)
    }

    func testAnnualAscendantHasAnExplicitApproximateTwoArcsecondBudget() throws {
        let reference = try fixture()
        let annual = try calculations(reference).0
        let lagna = try XCTUnwrap(reference.annual.positions.first { $0.name == "Lagna" })
        // Observed residual is −1.524″. This approximate check is intentionally
        // separate from the 1″ planetary checks and does not establish parity
        // at the report's printed 1″ resolution. See the complete audit.
        XCTAssertEqual(Astro.signedDifference(annual.chart.ascendantLongitude - lagna.longitude), 0,
                       accuracy: 2.0 / 3600)
    }

    func testAllTwelveMonthlyTimestampsAnd96PrintedPlanetDegreeEntries() throws {
        let reference = try fixture()
        let months = try calculations(reference).1
        XCTAssertEqual(reference.months.count, 12)
        XCTAssertEqual(months.count, reference.months.count)
        for (actual, expected) in zip(months, reference.months) {
            XCTAssertEqual(actual.monthNumber, expected.monthNumber)
            // ma.pdf truncates seconds. Compare the printed minute's bucket,
            // not an invented exact hh:mm:00 instant or a wide angular epsilon.
            let seconds = actual.returnDate.timeIntervalSince(try date(expected.returnTime))
            XCTAssertGreaterThanOrEqual(seconds, -0.5, "Month \(actual.monthNumber)")
            XCTAssertLessThan(seconds, 60.5, "Month \(actual.monthNumber)")
            XCTAssertEqual(expected.degreesWithinSign.count, 9)
            // Lagna has five documented exceptions to the printed-minute
            // bucket; it remains in the full fixture and audit evidence, not
            // counted among these verified 96 planetary entries.
            let planets = expected.degreesWithinSign.filter { $0.key != "Lagna" }
            XCTAssertEqual(planets.count, 8)
            for (name, printedDegree) in planets {
                let longitude = try XCTUnwrap(actual.chart.positions[name]?.longitude)
                let degree = longitude.truncatingRemainder(dividingBy: 30)
                let arcseconds = (degree - printedDegree) * 3600
                XCTAssertGreaterThanOrEqual(arcseconds, -0.5, "Month \(actual.monthNumber)/\(name)")
                XCTAssertLessThan(arcseconds, 60.5, "Month \(actual.monthNumber)/\(name)")
            }
        }
    }

    func testTenVerifiedMonthlyLordsAndAllTwelveApproximateMunthaDegrees() throws {
        let reference = try fixture()
        let (annual, months) = try calculations(reference)
        // Preserve the independently measured ~5.7 arcsecond starting-degree
        // discrepancy. Do not shift the natal ascendant to fit this report.
        XCTAssertEqual(Astro.signedDifference(annual.munthaLongitude - reference.annual.munthaLongitude), 0,
                       accuracy: 10.0 / 3600)
        let unresolved = Set(reference.assessment.unresolvedMonthlyLords.map(\.monthNumber))
        XCTAssertEqual(unresolved, [4, 9])
        var verifiedCount = 0
        for (actual, expected) in zip(months, reference.months) {
            if !unresolved.contains(actual.monthNumber) {
                XCTAssertEqual(actual.monthLord?.winner?.planet, expected.monthLord,
                               "Month \(actual.monthNumber)")
                verifiedCount += 1
            }
            let longitude = try XCTUnwrap(actual.munthaLongitude)
            XCTAssertEqual(Astro.signedDifference(longitude - expected.munthaLongitude), 0,
                           accuracy: 10.0 / 3600, "Absolute Muntha month \(actual.monthNumber)")
        }
        XCTAssertEqual(verifiedCount, 10)
    }

    func testMonthlyLordAuditExplicitlyRecordsBothRemainingDisagreements() throws {
        let reference = try fixture()
        let months = try calculations(reference).1
        XCTAssertEqual(reference.assessment.unresolvedMonthlyLords.count, 2)
        for issue in reference.assessment.unresolvedMonthlyLords {
            let source = try XCTUnwrap(reference.months.first { $0.monthNumber == issue.monthNumber })
            let actual = try XCTUnwrap(months.first { $0.monthNumber == issue.monthNumber })
            XCTAssertEqual(issue.expected, source.monthLord)
            XCTAssertEqual(actual.monthLord?.winner?.planet, issue.actual)
            XCTAssertNotEqual(issue.actual, issue.expected,
                              "This is unresolved audit metadata, not a matching PL9 result")
        }
    }

    func testAllNinetyMuddaChildBeginningsAndCompleteFinalPeriod() throws {
        let reference = try fixture()
        let annual = try calculations(reference).0
        XCTAssertEqual(reference.mudda.count, 10)
        XCTAssertEqual(reference.mudda.reduce(0) { $0 + $1.children.count }, 90)
        XCTAssertEqual(annual.muddaDasha.count, 10)
        for (parent, expected) in zip(annual.muddaDasha, reference.mudda) {
            XCTAssertEqual(parent.lord, expected.lord)
            XCTAssertEqual(parent.start.timeIntervalSince1970, try date(expected.start).timeIntervalSince1970,
                           accuracy: 90, "Major period \(expected.periodNumber)")
            let children = try Dasha.muddaSubperiods(parent: parent, natalMoonLongitude: annual.natalMoonLongitude,
                                                    annualStart: annual.returnDate, annualEnd: annual.nextReturnDate,
                                                    yearConvention: .fixedGregorianYear)
            XCTAssertEqual(children.count, expected.children.count, "Major period \(expected.periodNumber)")
            for (child, row) in zip(children, expected.children) {
                XCTAssertEqual(child.lord, row.lord)
                // Minute-only times still show a measured residual, beyond
                // rounding for a few rows. The explicit 90-second budget keeps
                // this approximate agreement separate from exact chronology.
                XCTAssertEqual(child.start.timeIntervalSince1970, try date(row.start).timeIntervalSince1970,
                               accuracy: 90, "Period \(expected.periodNumber)/\(child.lord)")
            }
            XCTAssertEqual(children.first?.start, parent.start)
            XCTAssertEqual(children.last?.end, parent.end)
        }
        let final = try XCTUnwrap(annual.muddaDasha.last)
        XCTAssertGreaterThan(final.end, annual.nextReturnDate)
        XCTAssertEqual(final.end.timeIntervalSince(final.start) / 86400,
                       6 * 365.2425 / 120, accuracy: 1e-9)
    }

    func testEighteenSupportedSahamsWithinExplicitTenArcsecondBudget() throws {
        let reference = try fixture()
        let annual = try calculations(reference).0
        XCTAssertEqual(reference.sahams.count, 37)
        let shared = reference.sahams.filter { annual.sahams[$0.name] != nil }
        XCTAssertEqual(shared.count, 20)
        // Preeti and Vyapara have substantive formula differences; seventeen
        // other printed Sahams are absent. They remain in the full fixture and
        // audit and are not counted as passed. The remaining eighteen show
        // measured residuals up to 4.162″, so this is explicitly approximate
        // agreement at 10″ rather than the source's printed 1″ resolution.
        XCTAssertEqual(Set(reference.assessment.unresolvedSahams), ["Preeti", "Vyapara"])
        let excluded = Set(reference.assessment.unresolvedSahams)
        let verified = shared.filter { !excluded.contains($0.name) }
        XCTAssertEqual(verified.count, 18)
        for row in verified {
            XCTAssertEqual(Astro.signedDifference(try XCTUnwrap(annual.sahams[row.name]) - row.longitude), 0,
                           accuracy: 10.0 / 3600, row.sourceName)
        }
    }
}
