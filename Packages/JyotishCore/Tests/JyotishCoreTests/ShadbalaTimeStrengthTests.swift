import Foundation
import XCTest
@testable import JyotishCore

final class ShadbalaTimeStrengthTests: XCTestCase {
    private struct Reference: Decodable { let planetOrder: [String]; let rows: [String: [Double]] }
    private struct PublishedReference: Decodable {
        struct Case: Decodable {
            struct Input: Decodable { let jdUt: Double; let latitude: Double; let longitudeEast: Double }
            let id: String
            let input: Input
            let rows: [String: [String: Double]]
        }
        let cases: [Case]
    }

    private func reference() throws -> Reference {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9Shadbala", withExtension: "json"))
        return try JSONDecoder().decode(Reference.self, from: Data(contentsOf: url))
    }

    private func natal() throws -> Chart {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                   nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast)
    }

    func testAllNineTimeComponentsMatchSuppliedPL9Table() throws {
        let chart = try natal()
        let report = try ShadbalaTimeStrength.calculate(chart: chart, latitude: 45.45, longitude: 16 + 22.0 / 60)
        let fixture = try reference()
        let fields: [(String, KeyPath<ShadbalaTimeComponents, Double>)] = [
            ("paksha", \.paksha), ("tribhaga", \.tribhaga), ("varsha", \.varsha),
            ("maasa", \.maasa), ("vaara", \.vaara), ("hora", \.hora),
            ("ayana", \.ayana), ("yuddha", \.yuddha), ("nataUnnata", \.nataUnnata)
        ]
        XCTAssertEqual(report.count, 7)
        for (index, name) in fixture.planetOrder.enumerated() {
            let row = try XCTUnwrap(report[name])
            for (key, path) in fields {
                XCTAssertEqual(row[keyPath: path], try XCTUnwrap(fixture.rows[key]?[index]), accuracy: 0.005 + 1e-9,
                               "\(name) \(key) must agree with the independently transcribed PDF")
            }
            let expectedKaala = try XCTUnwrap(fixture.rows["kaala"]?[index])
            XCTAssertEqual(row.total, expectedKaala, accuracy: 0.005 + 1e-9)
        }
    }

    func testAyanaUsesTropicalSineConventionWithoutDoublingSun() throws {
        XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Sunce", tropicalLongitude: 90), 60, accuracy: 1e-12)
        XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Sunce", tropicalLongitude: 270), 0, accuracy: 1e-12)
        XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Mjesec", tropicalLongitude: 270), 60, accuracy: 1e-12)
        XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Merkur", tropicalLongitude: 90), 60, accuracy: 1e-12)
        XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Merkur", tropicalLongitude: 270), 60, accuracy: 1e-12)
        XCTAssertEqual(try ShadbalaTimeStrength.ayana(planet: "Venera", tropicalLongitude: -90), 0, accuracy: 1e-12)
        XCTAssertThrowsError(try ShadbalaTimeStrength.ayana(planet: "Rahu", tropicalLongitude: 90))
        XCTAssertThrowsError(try ShadbalaTimeStrength.ayana(planet: "Sunce", tropicalLongitude: .nan))
    }

    func testAllTimePartsAgainstFiveIndependentlyPublishedPL9PrintoutTranscriptions() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "PL9TimeStrengthPublished", withExtension: "json"))
        let fixture = try JSONDecoder().decode(PublishedReference.self, from: Data(contentsOf: url))
        let fields: [String: KeyPath<ShadbalaTimeComponents, Double>] = [
            "nataUnnata": \.nataUnnata, "paksha": \.paksha, "tribhaga": \.tribhaga,
            "varsha": \.varsha, "maasa": \.maasa, "vaara": \.vaara, "hora": \.hora,
            "ayana": \.ayana, "yuddha": \.yuddha, "total": \.total
        ]
        for item in fixture.cases {
            let chart = try Ephemeris.chart(date: Ephemeris.date(julianDay: item.input.jdUt),
                                             latitude: item.input.latitude, longitude: item.input.longitudeEast,
                                             nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast)
            let actual = try ShadbalaTimeStrength.calculate(chart: chart, latitude: item.input.latitude,
                                                            longitude: item.input.longitudeEast)
            for (name, values) in item.rows {
                let row = try XCTUnwrap(actual[name])
                for (key, expected) in values {
                    XCTAssertEqual(row[keyPath: try XCTUnwrap(fields[key])], expected, accuracy: 0.005 + 1e-5,
                                   "\(item.id) \(name) \(key)")
                }
            }
        }
    }

    func testMercuryPreferenceUsesPL9EnumeratedAssociatesAndRejectsInvalidNodes() throws {
        var positions = try natal().positions
        XCTAssertTrue(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions),
                      "The reference Mercury shares Sagittarius with the Sun and Mars")
        positions["Merkur"] = PlanetPosition(name: "Merkur", longitude: 50, speed: 1)
        XCTAssertFalse(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions))
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 50, speed: 13)
        XCTAssertFalse(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions), "A waxing Moon is benefic")
        positions["Sunce"] = PlanetPosition(name: "Sunce", longitude: 100, speed: 1)
        XCTAssertFalse(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions),
                       "The PL9 Mercury association option does not include a waning Moon")
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 200, speed: 13)
        positions["Rahu"] = PlanetPosition(name: "Rahu", longitude: 55, speed: -0.05)
        XCTAssertTrue(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions), "A node's association is retained")
        positions["Rahu"] = PlanetPosition(name: "Rahu", longitude: .nan, speed: -0.05)
        XCTAssertThrowsError(try ShadbalaTimeStrength.isMercuryMalefic(positions: positions),
                             "Optional invalid nodes must be rejected before accessing their sign index")
    }

    func testMeanYearAndMonthLordsUseSharedThirtyAndThreeHundredSixtyDayCycles() throws {
        let jd = try natal().julianDay
        let days = ShadbalaTimeStrength.shadbalaDayCount(julianDay: jd, longitude: 16 + 22.0 / 60, isNight: false)
        let start = ShadbalaTimeStrength.meanYearAndMonthLords(dayCount: days)
        XCTAssertEqual(start.year, "Mjesec")
        XCTAssertEqual(start.month, "Sunce")
        let yearLater = ShadbalaTimeStrength.meanYearAndMonthLords(dayCount: days + 360)
        XCTAssertEqual(yearLater.year, "Jupiter") // weekday advances by 360 mod 7 = 3.
        XCTAssertEqual(yearLater.month, "Merkur") // twelve 30-day months advance by 24 mod 7 = 3.
        let monthLater = ShadbalaTimeStrength.meanYearAndMonthLords(dayCount: days + 30)
        XCTAssertEqual(monthLater.month, "Mars")
    }

    func testUnsupportedHighLatitudeIsExplicitlyUnavailable() throws {
        let natal = try natal()
        XCTAssertThrowsError(try ShadbalaTimeStrength.calculate(chart: natal, latitude: 89, longitude: 16.3)) { error in
            guard case ShadbalaTimeError.unsupportedLatitude = error else {
                return XCTFail("Polar horizon failure must be explicit: \(error)")
            }
        }
    }

    func testNighttimeUsesPreviousSunriseWeekdayAndNightThird() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T01:00:00Z"))
        let chart = try Ephemeris.chart(date: date, latitude: 45.45, longitude: 16 + 22.0 / 60,
                                       timeConvention: .historical2019Forecast)
        let report = try ShadbalaTimeStrength.calculate(chart: chart, latitude: 45.45, longitude: 16 + 22.0 / 60)
        XCTAssertEqual(report["Saturn"]?.vaara, 45, "Before Sunday sunrise the sunrise day is still Saturday")
        XCTAssertEqual(report["Venera"]?.tribhaga, 60, "01:00 UTC is the middle third of this long winter night")
        XCTAssertEqual(report["Jupiter"]?.tribhaga, 60)
        XCTAssertEqual(report.values.reduce(0) { $0 + $1.hora }, 60)
        XCTAssertEqual(report.values.reduce(0) { $0 + $1.tribhaga }, 120)
    }
}
