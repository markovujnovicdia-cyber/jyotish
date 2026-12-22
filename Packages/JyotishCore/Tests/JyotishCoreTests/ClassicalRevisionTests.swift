import Foundation
import XCTest
@testable import JyotishCore

final class ClassicalRevisionTests: XCTestCase {
    func testAllPadaBoundaries() throws {
        for n in 1...108 {
            let edge = Double(n * 10) / 3
            for (value, expected) in [(edge.nextDown, n - 1), (edge, n % 108), (edge.nextUp, n % 108)] {
                let star = try Nakshatra.at(longitude: value)
                XCTAssertEqual(star.index * 4 + star.pada - 1, expected)
                XCTAssertEqual(try Varga.d9.signIndex(longitude: value), expected % 12)
                XCTAssertTrue((0..<1).contains(star.fractionElapsed))
            }
        }
    }

    func testSameZagrebNight() throws {
        func gulika(_ stamp: String) throws -> GulikaResult {
            let date = try XCTUnwrap(ISO8601DateFormatter().date(from: stamp))
            let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb"))
            return try SpecialPoints.gulika(julianDay: Ephemeris.julianDay(date: date),
                localDate: BirthMoment.localDateString(date, zoneID: zone.identifier),
                latitude: 45.44, longitude: 16.28, timeZone: zone)
        }
        let a = try gulika("2026-12-21T21:00:00+01:00"), b = try gulika("2026-12-22T02:00:00+01:00")
        XCTAssertFalse(a.isDayBirth)
        XCTAssertEqual(a.weekdayForLord, 0)
        XCTAssertEqual(a.segmentNumber, 2)
        XCTAssertEqual(a.segmentNumber, b.segmentNumber)
        XCTAssertEqual(a.periodStart.timeIntervalSince(b.periodStart), 0, accuracy: 0.001)
        XCTAssertEqual(a.longitude, b.longitude, accuracy: 1e-6)
    }

    func testClassicalSeparationAndMotion() throws {
        let slow = PlanetPosition(name: "Saturn", longitude: 100, speed: 0.03)
        for d in [0, 0.5, 1, 1.01] {
            let fast = PlanetPosition(name: "Jupiter", longitude: 10 + d, speed: 0.1)
            let r = try Tajika.relation(fast, slow)
            XCTAssertEqual(r.isExact, d == 0)
            XCTAssertEqual(r.ithasala, d < 1)
            XCTAssertEqual(r.isarapha, d >= 1)
            XCTAssertEqual(r.isSeparating, d > 0)
        }
        let retro = PlanetPosition(name: "Merkur", longitude: 12, speed: -1)
        XCTAssertTrue(try Tajika.relation(retro, slow).isApplying)
        let still = PlanetPosition(name: "Venera", longitude: 102, speed: 0)
        XCTAssertFalse(try Tajika.relation(still, .init(name: "Mars", longitude: 100, speed: 0)).ithasala)
        XCTAssertThrowsError(try Tajika.relation(still, still))
        XCTAssertNil(try Tajika.relation(.init(name: "Mars", longitude: 359, speed: 1),
                                           .init(name: "Venera", longitude: 1, speed: 0.5)).aspect)
    }

    private func context(_ asc: Int, mercury: Double, mars: Double, saturn: Double, venus: Double = 192) -> SahamaChartContext {
        let values = [42.0, mercury, venus, 282, mars, 347, saturn]
        let speeds = [13.0, 1.4, 1.1, 1, 0.6, 0.08, 0.03]
        let positions = Dictionary(uniqueKeysWithValues: Tajika.planets.enumerated().map { i, name in
            (name, PlanetPosition(name: name, longitude: values[i], speed: speeds[i]))
        })
        return .init(chart: .init(julianDay: 2451545, ascendantLongitude: Double(30 * asc + 2), positions: positions), isDay: true)
    }

    func testManauFromChapterThree() throws {
        for mars in [71.0, 69, 79, 100, 220] {
            let chart = context(5, mercury: 160, mars: mars, saturn: 195)
            let checks = SahamaYogaEngine.evaluate(context: chart, sahamaLord: "Merkur")
            let row = try XCTUnwrap(checks.first { $0.name == "Manau" && $0.counterpart == "Jupiter" })
            let positive = mars == 71 || mars == 69
            XCTAssertEqual(row.found, positive)
            XCTAssertEqual(row.helpers, positive ? ["Mars"] : [])
            XCTAssertEqual(checks.first { $0.name == "Radda" && $0.counterpart == "Jupiter" }?.found, false)
        }
    }

    func testMarsPairsAndSaturnSweep() throws {
        for asc in 0..<12 {
            for sign in 0..<12 {
                let chart = context(asc, mercury: 213.7422, mars: 130, saturn: Double(30 * sign + 10), venus: 186.8367)
                for name in ["Merkur", "Venera"] {
                    let p = chart.chart.positions[name]!
                    let r = try Tajika.relation(p, chart.chart.positions["Mars"]!)
                    XCTAssertEqual(r.aspect, name == "Merkur" ? "kvadrat" : "sekstil")
                    XCTAssertEqual(r.orbDifference, name == "Merkur" ? 6.2578 : 3.1633, accuracy: 1e-9)
                    let checks = SahamaYogaEngine.evaluate(context: chart, sahamaLord: name).filter { $0.counterpart == "Mars" }
                    let manau = try XCTUnwrap(checks.first { $0.name == "Manau" })
                    let hostile = (sign - p.signIndex) % 3 == 0
                    XCTAssertEqual(manau.helpers, hostile ? ["Saturn"] : [])
                    XCTAssertEqual(manau.found, hostile)
                    let radda = try XCTUnwrap(checks.first { $0.name == "Radda" })
                    let a = Astro.house(sign: p.signIndex, ascendantSign: asc)
                    let b = Astro.house(sign: 4, ascendantSign: asc)
                    let weakness = [6,8,12].contains(a) || [6,8,12].contains(b)
                    let delay = Set([a % 3, b % 3]) == Set([0,1])
                    XCTAssertEqual(radda.found, weakness || delay)
                    if asc == 7 && sign == 11 {
                        XCTAssertEqual(manau.found, false)
                        XCTAssertEqual(radda.found, name == "Venera")
                        if name == "Venera" { XCTAssertTrue(radda.note!.contains("12.")) }
                    }
                }
            }
        }
    }

    func testVivahaAndMudda() throws {
        let input = context(7, mercury: 213, mars: 130, saturn: 354)
        for day in [true, false] {
            let row = SahamaCalculator.calculate(id: "Vivaha", context: .init(chart: input.chart, isDay: day))
            XCTAssertEqual(row.longitude, 80)
            XCTAssertEqual(row.appliedCorrection, 30)
        }
        let date = Date(timeIntervalSince1970: 0)
        let period = DashaPeriod(lord: "Sunce", start: date, end: date.addingTimeInterval(18 * 86400))
        let children = try Dasha.muddaSubperiods(parent: period, annualStart: date, annualEnd: date.addingTimeInterval(360 * 86400), elapsedFraction: 0)
        XCTAssertEqual(children[1].lord, "Mjesec")
        XCTAssertEqual(children[1].end.timeIntervalSince(children[1].start) / 86400, 2.4, accuracy: 1e-9)
    }
}
