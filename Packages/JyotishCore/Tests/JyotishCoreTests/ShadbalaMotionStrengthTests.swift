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

    func testSwissJ2000MotionAnglesAndAllSevenStrengths() throws {
        // Independent pyswisseph 2.10.03 get_orbital_elements[9] and calc, TT at J2000 UT.
        let expected = ["Sunce": (280.463864237,280.378577879), "Merkur": (252.253728125,271.905874357),
                        "Venera": (181.980297210,241.577602759), "Mars": (355.456278069,327.975457507),
                        "Jupiter": (34.376182585,25.258045808), "Saturn": (50.004479727,40.398538501)]
        let inputs = try Ephemeris.motionInputs(2451545)
        let rows = try ShadbalaMotionStrength.calculate(chart: chart(), latitude: 0, longitude: 0,
            timeConvention: .currentSwiss, timeStrength: timeValues)
        XCTAssertEqual(rows.count, 7)
        for (name, pair) in expected {
            let item = try XCTUnwrap(inputs[name])
            XCTAssertEqual(item.mean, pair.0, accuracy: 1e-6)
            XCTAssertEqual(item.actual, pair.1, accuracy: 1e-6)
            if name == "Sunce" { continue }
            let inner = ["Merkur", "Venera"].contains(name)
            let sun = expected["Sunce"]!.0
            let arc = abs((inner ? pair.0 : sun) - ((inner ? sun : pair.0) + pair.1) / 2)
            XCTAssertEqual(try XCTUnwrap(rows[name]), min(arc, 360 - arc) / 3, accuracy: 1e-6)
        }
    }

    func testMotionMidpointAndCircularWrap() {
        XCTAssertEqual(ShadbalaMotionStrength.strength(mean: 359, actual: 1, apogee: 180), 60)
        XCTAssertEqual(ShadbalaMotionStrength.strength(mean: 1, actual: 359, apogee: 0), 0)
    }

    func testMotionHasNoStationTableCutoff() throws {
        for jd in [2378497.0, 2500000.0, 2597639.5] {
            let values = try Ephemeris.motionInputs(jd)
            XCTAssertEqual(values.count, 6)
        }
    }

    func testSunAndMoonReuseComputedComponentsAndLocationDoesNotChangeGeocentricMotion() throws {
        let first = try ShadbalaMotionStrength.calculate(chart: chart(), latitude: 45.45, longitude: 16.3667,
                                                         timeConvention: .currentSwiss, timeStrength: timeValues)
        let second = try ShadbalaMotionStrength.calculate(chart: chart(), latitude: -33.86, longitude: 151.21,
                                                          timeConvention: .currentSwiss, timeStrength: timeValues)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.count, 7)
        XCTAssertEqual(first["Sunce"], 12)
        XCTAssertEqual(first["Mjesec"], 24)
        XCTAssertTrue(first.values.allSatisfy { $0.isFinite && (0...60).contains($0) })
    }

    func testInvalidInputsAndUnsupportedSeriesThrowRatherThanBecomingZero() throws {
        XCTAssertThrowsError(try Ephemeris.motionInputs(.nan))
        XCTAssertThrowsError(try Ephemeris.motionInputs(0))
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
