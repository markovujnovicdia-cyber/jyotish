import Foundation
import XCTest
@testable import JyotishCore

final class BhavaChalitTests: XCTestCase {
    private let latitude = 45.46608
    private let longitude = 16.37748

    private func referenceChart() throws -> Chart {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-11-04T12:28:00Z"))
        return try Ephemeris.chart(date: date, latitude: latitude, longitude: longitude)
    }

    func testUnequalQuadrantsAcrossZeroAndTwelfthToFirstJunction() throws {
        let midpoints: [Double] = [350, 25, 60, 95, 120, 145, 170, 205, 240, 275, 300, 325]
        let chart = try BhavaChalit(midpoints: midpoints)
        XCTAssertEqual(chart.houses.map(\.number), Array(1...12))
        XCTAssertEqual(chart.houses.map(\.middle), midpoints)
        let first = try XCTUnwrap(chart.houses.first)
        XCTAssertEqual(first.start, 337.5, accuracy: 1e-10)
        XCTAssertEqual(first.end, 7.5, accuracy: 1e-10)
        for value in [-10.0, 0, 7.49, 350, 360, 720] {
            XCTAssertEqual(chart.house(at: value), 1)
        }
        XCTAssertEqual(chart.house(at: -22.51), 12)
        XCTAssertEqual(chart.house(at: 367.51), 2)
        XCTAssertNil(chart.house(at: -22.5))
        XCTAssertNil(chart.house(at: 367.5))
    }

    func testJunctionAtZeroAndNumericalToleranceOnBothSides() throws {
        let chart = try BhavaChalit(midpoints: (0..<12).map { Double(15 + 30 * $0) })
        for value in [0.0, 360, -360, 5e-10, -5e-10, 30 - 5e-10, 30 + 5e-10] {
            XCTAssertNil(chart.house(at: value))
        }
        XCTAssertEqual(chart.house(at: -2e-9), 12)
        XCTAssertEqual(chart.house(at: 2e-9), 1)
        XCTAssertEqual(chart.house(at: 30 - 2e-9), 1)
        XCTAssertEqual(chart.house(at: 30 + 2e-9), 2)
    }

    func testRejectsIncompleteNonfiniteAndDisorderedGeometry() throws {
        let valid = (0..<12).map { Double($0 * 30) }
        XCTAssertThrowsError(try BhavaChalit(midpoints: []))
        XCTAssertThrowsError(try BhavaChalit(midpoints: Array(valid.dropLast())))
        XCTAssertThrowsError(try BhavaChalit(midpoints: valid + [350]))
        var swapped = valid
        swapped.swapAt(3, 4)
        XCTAssertThrowsError(try BhavaChalit(midpoints: swapped))
        var duplicate = valid
        duplicate[11] = duplicate[0]
        XCTAssertThrowsError(try BhavaChalit(midpoints: duplicate))
        let chart = try BhavaChalit(midpoints: valid)
        for value in [Double.nan, .infinity, -.infinity] {
            var invalid = valid
            invalid[6] = value
            XCTAssertThrowsError(try BhavaChalit(midpoints: invalid))
            XCTAssertNil(chart.house(at: value))
        }
    }

    func testInvalidCoordinatesDoNotFallBackToWholeSigns() throws {
        let chart = try referenceChart()
        XCTAssertThrowsError(try BhavaChalit(chart: chart, latitude: .nan, longitude: longitude))
        XCTAssertThrowsError(try BhavaChalit(chart: chart, latitude: latitude, longitude: 181))
    }

    func testAnnualReferenceSeparatesSignHousesFromBhavas() throws {
        let chart = try referenceChart()
        let bhavas = try BhavaChalit(chart: chart, latitude: latitude, longitude: longitude)
        // The reference is rounded to a minute. Check the angles independently
        // before comparing the two house assignments for each planet.
        let first = try XCTUnwrap(bhavas.houses.first)
        let tenth = try XCTUnwrap(bhavas.houses.first { $0.number == 10 })
        XCTAssertEqual(first.middle, 294.41, accuracy: 0.05)
        XCTAssertEqual(first.start, 282.78, accuracy: 0.05)
        XCTAssertEqual(first.end, 312.78, accuracy: 0.05)
        XCTAssertEqual(tenth.middle, 224.62, accuracy: 0.05)
        XCTAssertEqual(tenth.start, 206.26, accuracy: 0.05)
        let expected: [(String, Int, Int)] = [
            ("Sunce", 10, 9), ("Mjesec", 8, 8), ("Mars", 7, 7),
            ("Merkur", 10, 9), ("Jupiter", 8, 7), ("Venera", 10, 9),
            ("Saturn", 3, 2), ("Rahu", 2, 1), ("Ketu", 8, 7)
        ]
        for (name, signHouse, bhava) in expected {
            let planet = try XCTUnwrap(chart.positions[name])
            XCTAssertEqual(Astro.house(sign: planet.signIndex, ascendantSign: chart.ascendantSign), signHouse, name)
            XCTAssertEqual(bhavas.house(at: planet.longitude), bhava, name)
        }
    }

    func testEachMonthlyChartHasItsOwnContinuousCircle() throws {
        let annual = try referenceChart()
        let sun = try XCTUnwrap(annual.positions["Sunce"]?.longitude)
        let months = try Annual.masa(natalSunLongitude: sun, annualJulianDay: annual.julianDay,
                                     latitude: latitude, longitude: longitude)
        XCTAssertEqual(months.count, 12)
        for month in months {
            let chart = try BhavaChalit(chart: month.chart, latitude: latitude, longitude: longitude)
            let houses = chart.houses
            guard houses.count == 12 else { return XCTFail("Expected 12 houses for month \(month.monthNumber)") }
            XCTAssertEqual(houses[0].middle, month.chart.ascendantLongitude, accuracy: 1e-9)
            var total = 0.0
            for (index, house) in houses.enumerated() {
                let next = houses[(index + 1) % 12]
                XCTAssertEqual(house.end, next.start, accuracy: 1e-9)
                XCTAssertEqual(chart.house(at: house.middle), index + 1)
                XCTAssertNil(chart.house(at: house.end))
                XCTAssertEqual(chart.house(at: house.end - 1e-6), house.number)
                XCTAssertEqual(chart.house(at: house.end + 1e-6), next.number)
                let width = Astro.normalize(house.end - house.start)
                XCTAssertGreaterThan(width, 0)
                total += width
            }
            XCTAssertEqual(total, 360, accuracy: 1e-8)
        }
    }
}
