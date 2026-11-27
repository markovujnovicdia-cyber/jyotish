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
            sahamsConvention: .parasharaLight, nodeConvention: .meanTropicalTrueAyanamsa,
            timeConvention: .parasharaLight2000, varsheshwaraConvention: .parasharaLight,
            panchavargiyaConvention: .tajika, muddaCoverage: .completeFinalPeriod
        )
        let natal = try Ephemeris.chart(date: date(input.birthUTC), latitude: input.latitude,
                                       longitude: input.longitude, nodeConvention: .meanTropicalTrueAyanamsa,
                                       timeConvention: .parasharaLight2000)
        let sun = try XCTUnwrap(natal.positions["Sunce"]?.longitude)
        let months = try Annual.masa(natalSunLongitude: sun, annualJulianDay: annual.chart.julianDay,
                                    latitude: input.latitude, longitude: input.longitude,
                                    nodeConvention: .meanTropicalTrueAyanamsa,
                                    timeConvention: .parasharaLight2000, annualContext: annual)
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
        // Retain the explicit approximate angular budget separately from the
        // 1″ planetary checks. Current residuals are measured in the audit;
        // this 2″ assertion alone does not establish printed-second parity.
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
            // The previous-profile audit recorded five Lagna minute-bucket
            // exceptions. They are not reclassified by this planetary check;
            // Lagna remains in the full fixture, outside these 96 entries.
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

    func testAllTwelveMonthlyLordsAndApproximateMunthaDegrees() throws {
        let reference = try fixture()
        let (annual, months) = try calculations(reference)
        // Retain the prior audit's explicit 10″ budget; that profile measured
        // a ~5.7″ starting-degree difference. This is not a measurement of
        // the new profile, and no natal ascendant is shifted to fit the PDF.
        XCTAssertEqual(Astro.signedDifference(annual.munthaLongitude - reference.annual.munthaLongitude), 0,
                       accuracy: 10.0 / 3600)
        XCTAssertEqual(months.count, 12)
        XCTAssertEqual(reference.months.count, 12)
        for (actual, expected) in zip(months, reference.months) {
            XCTAssertEqual(actual.monthLord?.winner?.planet, expected.monthLord,
                           "Month \(actual.monthNumber)")
            let longitude = try XCTUnwrap(actual.munthaLongitude)
            XCTAssertEqual(Astro.signedDifference(longitude - expected.munthaLongitude), 0,
                           accuracy: 10.0 / 3600, "Absolute Muntha month \(actual.monthNumber)")
        }
        // ma.pdf independently supplies every categorical winner. Unlike the
        // approximate degree checks above, none of the twelve lord labels is
        // omitted or accepted under a numerical tolerance.
        XCTAssertTrue(reference.assessment.unresolvedMonthlyLords.isEmpty)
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

    func testAllTwentyExistingSahamsMatchWithinOneArcsecond() throws {
        let reference = try fixture()
        let annual = try calculations(reference).0
        XCTAssertEqual(reference.sahams.count, 37)
        let shared = reference.sahams.filter { annual.sahams[$0.name] != nil }
        XCTAssertEqual(shared.count, 20)
        XCTAssertEqual(Set(annual.sahams.keys), Set(Sahams.order))
        XCTAssertEqual(Set(shared.map(\.name)), Set(Sahams.order))
        XCTAssertTrue(reference.assessment.unresolvedSahams.isEmpty)
        // The explicit PL9 time/angle profile now supports comparison at the
        // printed coordinate's 1″ resolution for all twenty. This does not
        // assert identical rounding to 0.5″ or every unprinted decimal. The
        // seventeen other source names remain observations, not new outputs.
        for row in shared {
            XCTAssertEqual(Astro.signedDifference(try XCTUnwrap(annual.sahams[row.name]) - row.longitude), 0,
                           accuracy: 1.0 / 3600, row.sourceName)
        }
    }

    func testSeventeenSahamsFromPrintedPlanetaryInputsWithinRoundingBudget() throws {
        let reference = try fixture()
        let lagna = try XCTUnwrap(reference.annual.positions.first { $0.name == "Lagna" })
        let positions = try Dictionary(uniqueKeysWithValues: reference.annual.positions
            .filter { $0.name != "Lagna" }.map { row in
                (row.name, PlanetPosition(name: row.name, longitude: row.longitude,
                                          speed: try XCTUnwrap(row.speed)))
            })
        // The upload supplies no numerical Sripati middles. Populate the
        // required input with native cusps at the source's return instant,
        // but exclude all three cusp-dependent fields from this independent
        // printed-input formula check.
        let cusps = try Ephemeris.sripatiCusps(
            julianDay: Ephemeris.julianDay(date: date(reference.annual.returnTime)),
            latitude: reference.input.latitude, longitude: reference.input.longitude,
            timeConvention: .parasharaLight2000
        )
        let sun = try XCTUnwrap(positions["Sunce"]?.longitude)
        let actual = try Sahams.calculate(
            ascendant: lagna.longitude, positions: positions,
            isDay: Astro.normalize(sun - lagna.longitude) > 180,
            convention: .parasharaLight, houseCusps: cusps
        )
        let cuspDependent: Set<String> = ["Artha", "Labha", "Paradesa"]
        let expected = reference.sahams.filter {
            actual[$0.name] != nil && !cuspDependent.contains($0.name)
        }
        XCTAssertEqual(actual.count, 20)
        XCTAssertEqual(expected.count, 17)
        for row in expected {
            // Substitution of Punya/Vidya can leave five signed input-angle
            // terms. Half an arcsecond per printed input, plus half for the
            // printed result, bounds rounding propagation by 3″. This test
            // isolates formulas from the native Lagna/return calculation.
            XCTAssertEqual(Astro.signedDifference(try XCTUnwrap(actual[row.name]) - row.longitude), 0,
                           accuracy: 3.0 / 3600 + 1e-12, row.sourceName)
        }
    }
}
