import Foundation
import XCTest
@testable import JyotishCore

final class ShadbalaTimeStrengthTests: XCTestCase {
    private struct PublishedReference: Decodable {
        struct Case: Decodable {
            struct Input: Decodable { let jdUt: Double; let latitude: Double; let longitudeEast: Double }
            let id: String
            let input: Input
            let rows: [String: [String: Double]]
        }
        let cases: [Case]
    }

    private func natal() throws -> Chart {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                   nodeConvention: .swissSidereal, timeConvention: .currentSwiss)
    }

    func testApparentTimeAndSolarDay() throws {
        let c = try natal()
        let rows = try ShadbalaTimeStrength.calculate(chart: c, latitude: 45.45, longitude: 16.366666667)
        XCTAssertEqual(rows["Sunce"]!.nataUnnata + rows["Saturn"]!.nataUnnata, 60, accuracy: 1e-10)
        XCTAssertEqual(rows["Merkur"]!.nataUnnata, 60)
        XCTAssertEqual(rows["Mjesec"]!.paksha + rows["Mars"]!.paksha, 60, accuracy: 1e-10)
    }

    func testAyanaByKhandas() throws {
        for (angle, strength) in [(0.0,30.0),(15,37.5),(30,45),(45,50.5),(60,56),(75,58),(90,60),(120,56),(180,30),(270,0)] {
            XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Sunce", tropicalLongitude: angle), strength)
            XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Mjesec", tropicalLongitude: angle), 60 - strength)
            XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Merkur", tropicalLongitude: angle), 30 + abs(strength - 30))
        }
    }

    func testAllTimePartsAcrossFiveGeographicInputs() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9TimeStrengthPublished", withExtension: "json"))
        let fixture = try JSONDecoder().decode(PublishedReference.self, from: Data(contentsOf: url))
        for item in fixture.cases {
            let chart = try Ephemeris.chart(date: Ephemeris.date(julianDay: item.input.jdUt),
                                             latitude: item.input.latitude, longitude: item.input.longitudeEast,
                                             nodeConvention: .swissSidereal, timeConvention: .currentSwiss)
            let actual = try ShadbalaTimeStrength.calculate(chart: chart, latitude: item.input.latitude,
                                                            longitude: item.input.longitudeEast)
            XCTAssertEqual(actual.count, 7)
            XCTAssertEqual(actual.values.map(\.vaara).reduce(0,+), 45)
            XCTAssertEqual(actual.values.map(\.varsha).reduce(0,+), 15)
            XCTAssertEqual(actual.values.map(\.maasa).reduce(0,+), 30)
            XCTAssertEqual(actual.values.map(\.hora).reduce(0,+), 60)
            for row in actual.values {
                let contributions = [row.nataUnnata,row.paksha,row.tribhaga,row.varsha,row.maasa,row.vaara,row.hora,row.ayana,row.yuddha]
                XCTAssertTrue(contributions.allSatisfy { (0...60).contains($0) })
                XCTAssertEqual(row.total, contributions.reduce(0,+))
            }
        }
    }

    func testMercuryIncludesWaningMoonAndRejectsInvalidNodes() throws {
        var positions = try natal().positions
        XCTAssertTrue(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions),
                      "The reference Mercury shares Sagittarius with the Sun and Mars")
        positions["Merkur"] = PlanetPosition(name: "Merkur", longitude: 50, speed: 1)
        XCTAssertFalse(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions))
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 50, speed: 13)
        XCTAssertFalse(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions), "A waxing Moon is benefic")
        positions["Sunce"] = PlanetPosition(name: "Sunce", longitude: 100, speed: 1)
        XCTAssertTrue(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions))
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 200, speed: 13)
        positions["Rahu"] = PlanetPosition(name: "Rahu", longitude: 55, speed: -0.05)
        XCTAssertTrue(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions), "A node's association is retained")
        positions["Rahu"] = PlanetPosition(name: "Rahu", longitude: .nan, speed: -0.05)
        XCTAssertThrowsError(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions),
                             "Optional invalid nodes must be rejected before accessing their sign index")
    }

    func testMeanYearAndMonthLordsUseSharedThirtyAndThreeHundredSixtyDayCycles() throws {
        let days = ShadbalaTimeStrength.shadbalaDayCount(sunrise: 2400410.75, longitude: 0)
        XCTAssertEqual(days, 714404108573)
        let start = ShadbalaTimeStrength.meanYearAndMonthLords(dayCount: days)
        XCTAssertEqual(start.year, "Jupiter")
        XCTAssertEqual(start.month, "Saturn")
        let yearLater = ShadbalaTimeStrength.meanYearAndMonthLords(dayCount: days + 360)
        XCTAssertEqual(yearLater.year, "Sunce") // weekday advances by 360 mod 7 = 3.
        XCTAssertEqual(yearLater.month, "Mars") // twelve 30-day months advance by 24 mod 7 = 3.
        let monthLater = ShadbalaTimeStrength.meanYearAndMonthLords(dayCount: days + 30)
        XCTAssertEqual(monthLater.month, "Mjesec")
    }

    func testUnsupportedHighLatitudeIsExplicitlyUnavailable() throws {
        let natal = try natal()
        XCTAssertThrowsError(try ShadbalaTimeStrength.calculate(chart: natal, latitude: 89, longitude: 16.3)) { error in
            guard case EphemerisError.unavailableHorizon = error else {
                return XCTFail("Polar horizon failure must be explicit: \(error)")
            }
        }
    }

    func testNighttimeUsesPreviousSunriseWeekdayAndNightThird() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T01:00:00Z"))
        let chart = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                       timeConvention: .currentSwiss)
        let report = try ShadbalaTimeStrength.calculate(chart: chart, latitude: 45.45, longitude: 16 + 22.0 / 60)
        XCTAssertEqual(report["Saturn"]?.vaara, 45, "Before Sunday sunrise the sunrise day is still Saturday")
        XCTAssertEqual(report["Venera"]?.tribhaga, 60, "01:00 UTC is the middle third of this long winter night")
        XCTAssertEqual(report["Jupiter"]?.tribhaga, 60)
        XCTAssertEqual(report.values.reduce(0) { $0 + $1.hora }, 60)
        XCTAssertEqual(report.values.reduce(0) { $0 + $1.tribhaga }, 120)
    }
}
