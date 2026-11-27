import Foundation
import XCTest
@testable import JyotishCore

/// Checks the external sheet's arithmetic and the one implemented natal metric.
/// Passing source-algebra checks does not implement or validate full Shadbala.
final class ShadbalaUploadedReportTests: XCTestCase {
    private struct Fixture: Decodable {
        let schemaVersion: Int
        let planetOrder: [String]
        let virupasPerRupa: Double
        let rows: [String: [Double]]
        let printedDecimalPlaces: [String: Int]
        let chartIdentification: ChartIdentification
        let bhava: Bhava
    }
    private struct ChartIdentification: Decodable {
        let context: String
        let birthUTCFromEarlierConfirmedSettings: String
        let latitude: Double, longitude: Double, birthZone: String
    }
    private struct Bhava: Decodable {
        let houseNumbers: [Int], signIndices: [Int]
        let rows: [String: [Double]]
    }

    private func fixture() throws -> Fixture {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9Shadbala", withExtension: "json"))
        let value = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
        XCTAssertEqual(value.schemaVersion, 1)
        XCTAssertEqual(value.rows.count, 32)
        XCTAssertEqual(value.planetOrder, ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"])
        XCTAssertTrue(value.rows.values.allSatisfy { $0.count == 7 })
        return value
    }
    private func row(_ name: String, in value: Fixture) throws -> [Double] {
        try XCTUnwrap(value.rows[name], name)
    }
    private func assertPrintedSum(_ terms: [String], equals aggregate: String, in value: Fixture,
                                  file: StaticString = #filePath, line: UInt = #line) throws {
        let total = try row(aggregate, in: value)
        let sources = try terms.map { try row($0, in: value) }
        // Each independently rounded two-decimal value can differ by 0.005;
        // both the source terms and printed aggregate have that uncertainty.
        let budget = Double(terms.count + 1) * 0.005 + 1e-9
        for planet in 0..<7 {
            XCTAssertEqual(sources.reduce(0) { $0 + $1[planet] }, total[planet],
                           accuracy: budget, "\(value.planetOrder[planet])/\(aggregate)",
                           file: file, line: line)
        }
    }

    func testSthanaKaalaAndSixComponentTotalsAgreeWithinPrintedRoundingBounds() throws {
        let value = try fixture()
        try assertPrintedSum(["uchcha", "saptavargaja", "ojhayugma", "kendradi", "drekkana"],
                             equals: "sthana", in: value)
        try assertPrintedSum(["nataUnnata", "paksha", "tribhaga", "varsha", "maasa", "vaara", "hora", "ayana", "yuddha"],
                             equals: "kaala", in: value)
        try assertPrintedSum(["sthana", "dig", "kaala", "chesta", "naisargika", "drig"],
                             equals: "total", in: value)
    }

    func testPrintedRupasAndRequiredRatiosAreDerivedFromTotalsAndMinimums() throws {
        let value = try fixture()
        let totals = try row("total", in: value)
        let rupas = try row("rupas", in: value)
        let minima = try row("minimumRequired", in: value)
        let ratios = try row("requiredRatio", in: value)
        XCTAssertEqual(value.virupasPerRupa, 60)
        XCTAssertEqual(minima, [390, 360, 300, 420, 390, 330, 300])
        for index in 0..<7 {
            XCTAssertEqual(totals[index] / 60, rupas[index], accuracy: 0.005 + 0.005 / 60 + 1e-9)
            XCTAssertEqual(totals[index] / minima[index], ratios[index],
                           accuracy: 0.005 + 0.005 / minima[index] + 1e-9)
        }
        // The printed "% of required" row is a multiplier: 1.49 means
        // approximately 149%, and is not the literal percentage 1.49%.
        XCTAssertGreaterThan(ratios[0] * 100, 100)
        XCTAssertLessThan(ratios[1], 1)
        XCTAssertTrue(ratios.enumerated().filter { $0.offset != 1 }.allSatisfy { $0.element > 1 })
    }

    func testRelativeRanksOrderRequiredRatiosRatherThanRawTotals() throws {
        let value = try fixture()
        let totals = try row("total", in: value)
        let minima = try row("minimumRequired", in: value)
        let ranks = try row("rank", in: value)
        XCTAssertEqual(Set(ranks.map(Int.init)), Set(1...7))
        let order = (0..<7).sorted { totals[$0] / minima[$0] > totals[$1] / minima[$1] }
        for (offset, planet) in order.enumerated() {
            XCTAssertEqual(ranks[planet], Double(offset + 1), value.planetOrder[planet])
        }
        let rawOrder = (0..<7).sorted { totals[$0] > totals[$1] }
        XCTAssertNotEqual(order, rawOrder)
        XCTAssertEqual(value.planetOrder[order[2]], "Mars")
        XCTAssertEqual(value.planetOrder[rawOrder[2]], "Merkur")
    }

    func testIshtaAndKashtaArePrintedComplementsWithoutAssumingTheirUnknownFormula() throws {
        let value = try fixture()
        let ishta = try row("ishta", in: value)
        let kashta = try row("kashta", in: value)
        for index in 0..<7 {
            XCTAssertEqual(ishta[index] + kashta[index], 60, accuracy: 0.01 + 1e-9)
        }
    }

    func testBhavaLordValuesUseTheMatchingPlanetTotalsAndWholeNumberDisplay() throws {
        let value = try fixture()
        XCTAssertEqual(value.bhava.houseNumbers, Array(1...12))
        XCTAssertEqual(value.bhava.signIndices, [11, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
        XCTAssertTrue(value.bhava.rows.values.allSatisfy { $0.count == 12 })
        let totals = try row("total", in: value)
        let fromLord = try XCTUnwrap(value.bhava.rows["From Lord"])
        for house in 0..<12 {
            let lord = Astro.signLords[value.bhava.signIndices[house]]
            let index = try XCTUnwrap(value.planetOrder.firstIndex(of: lord))
            // Values such as Jupiter 529.67 appear as 529, demonstrating this
            // row truncates rather than rounds the source planetary total.
            XCTAssertEqual(fromLord[house], Double(Int(totals[index])), "House \(house + 1)")
        }
        let terms = try ["From Lord", "Dig Bala", "Drishti", "Planets in", "Day-Night"].map {
            try XCTUnwrap(value.bhava.rows[$0])
        }
        let aggregate = try XCTUnwrap(value.bhava.rows["Bhava Bala Total"])
        // This integer table demonstrably mixes truncation/rounding. Allow at
        // most one unit of lost precision per displayed source and aggregate;
        // no unknown hidden decimal is invented to force an exact sum.
        let displayBudget = Double(terms.count + 1)
        for house in 0..<12 {
            XCTAssertEqual(terms.reduce(0) { $0 + $1[house] }, aggregate[house],
                           accuracy: displayBudget, "House \(house + 1)")
        }
    }

    func testNativeNatalUchchaMatchesAllSevenSourceValuesAtPrintedPrecision() throws {
        let value = try fixture()
        let input = value.chartIdentification
        XCTAssertEqual(input.context, "natal")
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: input.birthUTCFromEarlierConfirmedSettings))
        let chart = try Ephemeris.chart(date: birth, latitude: input.latitude, longitude: input.longitude,
                                       nodeConvention: .meanTropicalTrueAyanamsa,
                                       timeConvention: .historical2019Forecast)
        XCTAssertEqual(chart.ascendantSign, value.bhava.signIndices[0])
        let day = try Ephemeris.isDaytime(julianDay: chart.julianDay, latitude: input.latitude,
                                         longitude: input.longitude, timeConvention: .historical2019Forecast)
        let rows = try PlanetaryStrength.calculate(chart: chart, isDaytime: day)
        let expected = try row("uchcha", in: value)
        XCTAssertEqual(rows.map(\.planet), value.planetOrder)
        for (index, planet) in rows.enumerated() {
            XCTAssertEqual(planet.uchchaBala, expected[index], accuracy: 0.005 + 1e-9, planet.planet)
        }
    }

    func testNativeCompleteSBMatchesAllPrintedStrengthsTotalsRatiosAndRanks() throws {
        let value = try fixture()
        let input = value.chartIdentification
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: input.birthUTCFromEarlierConfirmedSettings))
        let chart = try Ephemeris.chart(date: birth, latitude: input.latitude, longitude: input.longitude,
                                       nodeConvention: .meanTropicalTrueAyanamsa,
                                       timeConvention: .historical2019Forecast)
        let report = try Shadbala.calculate(chart: chart, latitude: input.latitude, longitude: input.longitude,
                                            timeConvention: .historical2019Forecast)
        XCTAssertEqual(report.map(\.planet), value.planetOrder)
        let fields: [(String, KeyPath<ShadbalaRow, Double>)] = [
            ("sthana", \.sthana), ("dig", \.dig), ("kaala", \.kaala),
            ("chesta", \.chesta), ("naisargika", \.naisargika), ("drig", \.drig),
            ("total", \.total), ("rupas", \.rupas), ("requiredRatio", \.requiredRatio)
        ]
        for (index, planet) in report.enumerated() {
            for (key, path) in fields {
                let expected = try row(key, in: value)[index]
                XCTAssertEqual(planet[keyPath: path], expected, accuracy: 0.005 + 1e-9,
                               "\(planet.planet) \(key): independently transcribed sb.pdf")
            }
            XCTAssertEqual(planet.minimumRequired, try row("minimumRequired", in: value)[index])
            XCTAssertEqual(planet.rank, Int(try row("rank", in: value)[index]))
        }
    }
}
