import Foundation
import XCTest
@testable import JyotishCore

final class ShadbalaMotionStrengthTests: XCTestCase {
    private struct Source: Decodable { let rows: [String: [Double]] }
    private func chart() -> Chart {
        let positions = Dictionary(uniqueKeysWithValues: Astro.planetOrder.prefix(7).enumerated().map {
            ($0.element, PlanetPosition(name: $0.element, longitude: Double($0.offset) * 43, speed: 1))
        })
        return Chart(julianDay: 2451545, ascendantLongitude: 10, positions: positions)
    }
    private func components(ayana: Double = 12, paksha: Double = 24) -> ShadbalaTimeComponents {
        ShadbalaTimeComponents(nataUnnata: 0, paksha: paksha, tribhaga: 0, varsha: 0,
                              maasa: 0, vaara: 0, hora: 0, ayana: ayana, yuddha: 0)
    }
    private var timeValues: [String: ShadbalaTimeComponents] {
        ["Sunce": components(), "Mjesec": components()]
    }

    func testAllSevenChestaValuesMatchIndependentUserPL9Report() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9Shadbala", withExtension: "json"))
        let source = try JSONDecoder().decode(Source.self, from: Data(contentsOf: url))
        let expected = try XCTUnwrap(source.rows["chesta"])
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let natal = try Ephemeris.chart(date: birth, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                       nodeConvention: .meanTropicalTrueAyanamsa,
                                       timeConvention: .historical2019Forecast)
        // The external PDF is independent of the public compatibility spec.
        // No supplied Chesta value is used as a calculation input.
        let rows = try Shadbala.calculate(chart: natal, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                         timeConvention: .historical2019Forecast)
        XCTAssertEqual(rows.count, 7)
        XCTAssertEqual(expected.count, 7)
        for (index, row) in rows.enumerated() {
            XCTAssertEqual(row.chesta, expected[index], accuracy: 0.005 + 1e-9, row.planet)
        }
    }

    func testDailyStationSearchUsesTheCorrectDirectionAndFirstChangedSignSample() throws {
        let before = try ShadbalaMotionStrength.stationDate(top: 1000, beforeTop: true,
                                                           initialDistance: 10) { $0 < 994 ? 1 : -1 }
        XCTAssertEqual(before, 994)
        let after = try ShadbalaMotionStrength.stationDate(top: 1000, beforeTop: false,
                                                          initialDistance: 10) { $0 > 1007 ? 1 : -1 }
        XCTAssertEqual(after, 1007)
        var calls = 0
        let bounded = try ShadbalaMotionStrength.stationDate(top: 1000, beforeTop: true,
                                                            initialDistance: 10) { _ in calls += 1; return 1 }
        XCTAssertEqual(calls, 12, "Twelve total daily speed observations")
        XCTAssertEqual(bounded, 1001)
    }

    func testOrientedArcsRetrogradeAndCircularWrapping() throws {
        XCTAssertEqual(try ShadbalaMotionStrength.arcStrength(zero: 10, top: 100, station: 80, birth: 20,
                                                             retrograde: false, zeroAfterTop: false),
                       60 * 10.0 / 90, accuracy: 1e-10)
        XCTAssertEqual(try ShadbalaMotionStrength.arcStrength(zero: 100, top: 10, station: 20, birth: 60,
                                                             retrograde: false, zeroAfterTop: true),
                       60 * 40.0 / 90, accuracy: 1e-10)
        XCTAssertEqual(try ShadbalaMotionStrength.arcStrength(zero: 100, top: 10, station: 20, birth: 60,
                                                             retrograde: true, zeroAfterTop: true),
                       60, accuracy: 1e-10)
        XCTAssertEqual(try ShadbalaMotionStrength.arcStrength(zero: 0, top: 100, station: 80, birth: 350,
                                                             retrograde: false, zeroAfterTop: false),
                       6, accuracy: 1e-10)
        let original = try ShadbalaMotionStrength.arcStrength(zero: 350, top: 40, station: 20, birth: 10,
                                                              retrograde: false, zeroAfterTop: false)
        XCTAssertEqual(try ShadbalaMotionStrength.arcStrength(zero: -10, top: 400, station: 380, birth: 370,
                                                             retrograde: false, zeroAfterTop: false),
                       original, accuracy: 1e-10)
    }

    func testSunAndMoonReuseComputedComponentsAndLocationDoesNotChangeGeocentricMotion() throws {
        let first = try ShadbalaMotionStrength.calculate(chart: chart(), latitude: 45.45, longitude: 16.3667,
                                                         timeConvention: .historical2019Forecast, timeStrength: timeValues)
        let second = try ShadbalaMotionStrength.calculate(chart: chart(), latitude: -33.86, longitude: 151.21,
                                                          timeConvention: .historical2019Forecast, timeStrength: timeValues)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.count, 7)
        XCTAssertEqual(first["Sunce"], 12)
        XCTAssertEqual(first["Mjesec"], 24)
        XCTAssertTrue(first.values.allSatisfy { $0.isFinite && (0...60).contains($0) })
    }

    func testInvalidInputsAndUnsupportedSeriesThrowRatherThanBecomingZero() throws {
        XCTAssertThrowsError(try ShadbalaMotionStrength.cycleDates(planet: "Merkur", index: -1))
        XCTAssertThrowsError(try ShadbalaMotionStrength.cycleDates(planet: "Merkur", index: 767))
        XCTAssertThrowsError(try ShadbalaMotionStrength.motionCycle(planet: "Mars", birthJulianDay: 2378496.5))
        XCTAssertThrowsError(try ShadbalaMotionStrength.motionCycle(planet: "Mars", birthJulianDay: 2500000))
        XCTAssertThrowsError(try ShadbalaMotionStrength.motionCycle(planet: "Mars", birthJulianDay: .nan))
        XCTAssertThrowsError(try ShadbalaMotionStrength.arcStrength(zero: 0, top: 0, station: 0, birth: 0,
                                                                  retrograde: false, zeroAfterTop: false))
        XCTAssertThrowsError(try ShadbalaMotionStrength.stationDate(top: 1000, beforeTop: true,
                                                                   initialDistance: 10) { _ in .nan })
        XCTAssertThrowsError(try ShadbalaMotionStrength.calculate(chart: chart(), latitude: 90, longitude: 0,
                                                                 timeConvention: .currentSwiss, timeStrength: timeValues))
        XCTAssertThrowsError(try ShadbalaMotionStrength.calculate(chart: chart(), latitude: 0, longitude: 0,
                                                                 timeConvention: .currentSwiss, timeStrength: [:]))
        let invalid = ["Sunce": components(ayana: .nan), "Mjesec": components()]
        XCTAssertThrowsError(try ShadbalaMotionStrength.calculate(chart: chart(), latitude: 0, longitude: 0,
                                                                 timeConvention: .currentSwiss, timeStrength: invalid))
        let missing = Chart(julianDay: 2451545, ascendantLongitude: 0, positions: [:])
        XCTAssertThrowsError(try ShadbalaMotionStrength.calculate(chart: missing, latitude: 0, longitude: 0,
                                                                 timeConvention: .currentSwiss, timeStrength: timeValues))
    }
}
