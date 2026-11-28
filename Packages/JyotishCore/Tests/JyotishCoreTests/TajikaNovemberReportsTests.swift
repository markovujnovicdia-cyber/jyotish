import Foundation
import XCTest
@testable import JyotishCore

final class TajikaNovemberReportsTests: XCTestCase {
    private struct Fixture: Decodable { let reports: [Report] }
    private struct Report: Decodable {
        let sourceFile: String
        let reportedYogas: [ExpectedYoga]
        let modelInputBinding: Binding
    }
    private struct ExpectedYoga: Decodable {
        let name: String
        let active: Bool
        let pairs: [[String]]
    }
    private struct Binding: Decodable {
        let authority: String
        let annualYear: Int
        let birthUTC: String, birthZone: String
        let latitude: Double, longitude: Double
        let birthInputReference: InputReference
    }
    private struct InputReference: Decodable {
        let fixtureFile: String, jsonPointer: String
        let fields: [String]
    }
    private struct PriorFixture: Decodable { let input: PriorInput }
    private struct PriorInput: Decodable {
        let birthUTC: String, birthZone: String
        let latitude: Double, longitude: Double
    }
    private let supported: Set<String> = [
        "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Manau", "Kambula", "Radda", "Duparikutha"
    ]
    private let unconfirmed: Set<String> = [
        "Nakta", "Yamaya", "Gairi-Kambula", "Khallasara", "Duttota", "Tambira", "Kutta", "Durupha"
    ]

    private func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }

    private func pairKey(_ pair: [String]) -> String { pair.sorted().joined(separator: "/") }

    private func pairs(_ report: [TajikaYogaGroup], name: String) -> Set<String> {
        Set(report.first { $0.name == name }?.formations.filter { !$0.pair.isEmpty }
            .map { pairKey($0.pair) } ?? [])
    }

    private func annual(_ input: Binding) throws -> AnnualResult {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: input.birthUTC))
        return try Annual.calculate(
            birthDate: birth, latitude: input.latitude, longitude: input.longitude,
            year: input.annualYear, birthTimeZone: XCTUnwrap(TimeZone(identifier: input.birthZone)),
            tajikaConvention: .parasharaLight, muddaYearConvention: .fixedGregorianYear,
            sahamsConvention: .parasharaLight, nodeConvention: .meanTropicalTrueAyanamsa,
            timeConvention: .parasharaLight2000, varsheshwaraConvention: .parasharaLight,
            panchavargiyaConvention: .tajika, muddaCoverage: .completeFinalPeriod
        )
    }

    func testUserConfirmedYearBindingsPreserveThePreviouslyConfirmedBirthFacts() throws {
        let fixture = try load("PL9TajikaNovemberReports", as: Fixture.self)
        let prior = try load("PL9UploadedReports", as: PriorFixture.self).input
        let years = ["1.pdf": 2025, "2.pdf": 2026, "3.pdf": 2027]
        XCTAssertEqual(fixture.reports.count, 3)
        XCTAssertEqual(Set(fixture.reports.map(\.sourceFile)), Set(years.keys))
        for report in fixture.reports {
            let binding = report.modelInputBinding
            XCTAssertEqual(binding.annualYear, try XCTUnwrap(years[report.sourceFile]))
            XCTAssertTrue(binding.authority.contains("Explicit user confirmation"))
            XCTAssertEqual(binding.birthUTC, prior.birthUTC)
            XCTAssertEqual(binding.birthZone, prior.birthZone)
            XCTAssertEqual(binding.latitude, prior.latitude)
            XCTAssertEqual(binding.longitude, prior.longitude)
            XCTAssertEqual(binding.birthInputReference.fixtureFile, "PL9UploadedReports.json")
            XCTAssertEqual(binding.birthInputReference.jsonPointer, "/input")
            XCTAssertEqual(Set(binding.birthInputReference.fields), ["birthUTC", "birthZone", "latitude", "longitude"])
            XCTAssertEqual(report.reportedYogas.count, 16)
            XCTAssertEqual(Set(report.reportedYogas.map(\.name)).count, 16)
            // These positive and negative transfer observations remain source
            // facts even while the corresponding calculation is unconfirmed.
            XCTAssertEqual(try XCTUnwrap(report.reportedYogas.first { $0.name == "Nakta" }).active,
                           binding.annualYear == 2026)
            XCTAssertEqual(try XCTUnwrap(report.reportedYogas.first { $0.name == "Yamaya" }).active,
                           binding.annualYear == 2027)
        }
    }

    func testAllEightSupportedFamiliesMatchEachOfTheThreeComputedAnnualCharts() throws {
        let fixture = try load("PL9TajikaNovemberReports", as: Fixture.self)
        XCTAssertEqual(Set(PL9Tajika.supportedNames), supported)
        XCTAssertEqual(supported.count, 8)
        XCTAssertEqual(Set(Tajika.chartWideYogaLimitations), unconfirmed)
        XCTAssertEqual(unconfirmed.count, 8)
        XCTAssertTrue(supported.isDisjoint(with: unconfirmed))
        for expectedReport in fixture.reports {
            XCTAssertEqual(supported.union(unconfirmed), Set(expectedReport.reportedYogas.map(\.name)))
            let result = try annual(expectedReport.modelInputBinding)
            XCTAssertEqual(result.year, expectedReport.modelInputBinding.annualYear)
            XCTAssertEqual(result.tajikaConvention, .parasharaLight)
            XCTAssertEqual(result.timeConvention, .parasharaLight2000)
            let actual = try Tajika.activeYogas(positions: result.chart.positions,
                                                ascendantSign: result.chart.ascendantSign,
                                                aspectConvention: .parasharaLight)
            let expectedSupported = expectedReport.reportedYogas.filter { supported.contains($0.name) }
            XCTAssertEqual(expectedSupported.count, 8)
            for expected in expectedSupported {
                let context = "\(expectedReport.sourceFile)/\(result.year)/\(expected.name)"
                XCTAssertEqual(actual.contains { $0.name == expected.name }, expected.active, context)
                // Compare the printed pair identities directly. In particular
                // no endpoint/helper reinterpretation is applied to the source.
                XCTAssertEqual(pairs(actual, name: expected.name), Set(expected.pairs.map(pairKey)), context)
            }
            XCTAssertEqual(Set(actual.map(\.name)), Set(expectedSupported.filter(\.active).map(\.name)))
            // The Annual entry point must use the same convention as the
            // chart-wide report; otherwise the two aspect cards can disagree.
            XCTAssertEqual(Set(result.ithasala.map { pairKey([$0.planetA, $0.planetB]) }),
                           pairs(actual, name: "Ithasala"))
            XCTAssertEqual(Set(result.isarapha.map { pairKey([$0.planetA, $0.planetB]) }),
                           pairs(actual, name: "Isarapha"))
        }
    }

    func testMonthlyChartsUseTheSameCoherentConventionAndTheirOwnPositions() throws {
        let fixture = try load("PL9TajikaNovemberReports", as: Fixture.self)
        let input = try XCTUnwrap(fixture.reports.first { $0.modelInputBinding.annualYear == 2027 }).modelInputBinding
        let result = try annual(input)
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: input.birthUTC))
        let natalSun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birth),
                                                  timeConvention: .parasharaLight2000)
        let months = try Annual.masa(
            natalSunLongitude: natalSun, annualJulianDay: result.chart.julianDay,
            latitude: input.latitude, longitude: input.longitude,
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .parasharaLight2000,
            annualContext: result
        )
        XCTAssertEqual(months.count, 12)
        let annualReport = try Tajika.activeYogas(positions: result.chart.positions,
                                                  ascendantSign: result.chart.ascendantSign,
                                                  aspectConvention: .parasharaLight)
        var reports: [[TajikaYogaGroup]] = []
        for month in months {
            let report = try Tajika.activeYogas(positions: month.chart.positions,
                                                ascendantSign: month.chart.ascendantSign,
                                                aspectConvention: .parasharaLight)
            let applying = try Tajika.ithasala(positions: month.chart.positions,
                                              aspectConvention: .parasharaLight)
            let separating = try Tajika.isarapha(positions: month.chart.positions,
                                                 aspectConvention: .parasharaLight)
            XCTAssertEqual(pairs(report, name: "Ithasala"), Set(applying.map { pairKey([$0.planetA, $0.planetB]) }))
            XCTAssertEqual(pairs(report, name: "Isarapha"), Set(separating.map { pairKey([$0.planetA, $0.planetB]) }))
            XCTAssertTrue(Set(report.map(\.name)).isSubset(of: supported))
            reports.append(report)
        }
        XCTAssertEqual(reports.first, annualReport)
        XCTAssertTrue(reports.dropFirst().contains { $0 != annualReport })
        // No independent monthly yoga oracle was supplied. These checks cover
        // convention propagation and recomputation, not monthly PL9 parity.
    }
}
