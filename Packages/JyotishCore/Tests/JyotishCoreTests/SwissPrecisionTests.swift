import Foundation
import XCTest
@testable import JyotishCore

final class SwissPrecisionTests: XCTestCase {
    private struct Published: Decodable {
        struct Case: Decodable {
            struct Input: Decodable { let jdUt: Double; let latitude: Double; let longitudeEast: Double }
            let id: String
            let input: Input
            let ascendant: Double
            let sripatiMidpoints: [Double]
        }
        let cases: [Case]
    }

    // Independent pyswisseph 2.10.03 calc_ut, Lahiri, bundled Swiss files.
    func testSunAndMoonAcrossMeasuredAndProjectedDeltaT() throws {
        let cases: [(Double,Double,Double)] = [
            (2396758.5, 258.52781293780066, 112.64906238598932),
            (2415020.5, 257.6879881769786, 249.95095906245416),
            (2433376.5, 351.4800430739249, 201.54332192125938),
            (2451727.0, 76.08418321087741, 71.73321031259323),
            (2458300.5, 75.02159873910132, 285.4110350230834),
            (2458849.5, 255.87762571661384, 322.00653325986235),
            (2467797.5, 75.34545135114818, 150.78378062113376),
            (2443138.954861111, 251.27410839442905, 320.0724369314794),
            (2461401.78, 251.2738190813288, 116.45915465040257),
            (2597640.5, 249.3083444051009, 283.2918675346908),
        ]
        for (jd,sun,moon) in cases {
            let positions = try Ephemeris.positions(julianDay: jd)
            XCTAssertEqual(positions["Sunce"]!.longitude, sun, accuracy: 1e-8)
            XCTAssertEqual(positions["Mjesec"]!.longitude, moon, accuracy: 1e-8)
        }
        for jd in [Double.nan, .infinity, 2_000_000] { XCTAssertThrowsError(try Ephemeris.positions(julianDay: jd)) }
    }

    func testWorkedExampleUsesSwissGeometry() throws {
        let asc = try Ephemeris.ascendant(julianDay: 2448000.25, latitude: 28.6, longitude: 77.2)
        XCTAssertEqual(asc, 246.38079141041592, accuracy: 1e-8)
    }

    func testFiveAscendantsAndSixtySripatiMiddles() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "SwissAngles", withExtension: "json"))
        let fixture = try JSONDecoder().decode(Published.self, from: Data(contentsOf: url))
        XCTAssertEqual(fixture.cases.count, 5)
        for item in fixture.cases {
            let p = item.input
            let a = try Ephemeris.ascendant(julianDay: p.jdUt, latitude: p.latitude, longitude: p.longitudeEast)
            let c = try Ephemeris.sripatiCusps(julianDay: p.jdUt, latitude: p.latitude, longitude: p.longitudeEast)
            XCTAssertEqual(a, item.ascendant, accuracy: 1e-8)
            XCTAssertEqual(c.count, 12)
            for i in c.indices { XCTAssertEqual(c[i], item.sripatiMidpoints[i], accuracy: 1e-8) }
        }
    }

    func testAlternatingEpochsPreserveGeometry() throws {
        let a = try Ephemeris.ascendant(julianDay: 2448000, latitude: 45, longitude: 16)
        _ = try Ephemeris.positions(julianDay: 2530000)
        XCTAssertEqual(try Ephemeris.ascendant(julianDay: 2448000, latitude: 45, longitude: 16), a)
    }

    func testNatalAndAnnualLagnaMatchFirstCusp() throws {
        let date = Date(timeIntervalSince1970: 946728000)
        let annual = try Annual.calculate(birthDate: date, latitude: 45, longitude: 16, year: 2026)
        for chart in [try Ephemeris.chart(date: date, latitude: 45, longitude: 16), annual.chart] {
            let cusps = try Ephemeris.sripatiCusps(julianDay: chart.julianDay, latitude: 45, longitude: 16)
            XCTAssertEqual(cusps[0], chart.ascendantLongitude, accuracy: 1e-9)
        }
    }

    func testHighLatitudesUseSameSiderealPlanets() throws {
        let date = Date(timeIntervalSince1970: 946728000)
        let a = try Ephemeris.chart(date: date, latitude: 45, longitude: 16)
        let b = try Ephemeris.chart(date: date, latitude: 70, longitude: 16)
        XCTAssertEqual(a.positions,b.positions)
        XCTAssertNotEqual(a.ascendantLongitude,b.ascendantLongitude)
    }
}
