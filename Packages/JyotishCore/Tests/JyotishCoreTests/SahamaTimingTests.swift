import Foundation
import XCTest
@testable import JyotishCore

final class SahamaTimingTests: XCTestCase {
    private let epoch = Date(timeIntervalSince1970: 946728000)

    func testDirectedWrapUsesTwentyDegreesNotThreeHundredForty() throws {
        let arc = try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 10,
            lordLongitude: 350, latitude: 0, tropicalOffset: 0, obliquity: 0)
        XCTAssertEqual(arc, 20, accuracy: 1e-10)
        let reverse = try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 350,
            lordLongitude: 10, latitude: 0, tropicalOffset: 0, obliquity: 0)
        XCTAssertEqual(reverse, 340, accuracy: 1e-10)
    }

    func testRisingTimesDependOnLatitudeAndPartialSign() throws {
        let north = try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 30,
            lordLongitude: 0, latitude: 45, tropicalOffset: 0, obliquity: 23.4392911111)
        let south = try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 30,
            lordLongitude: 0, latitude: -45, tropicalOffset: 0, obliquity: 23.4392911111)
        XCTAssertLessThan(north, 30)
        XCTAssertGreaterThan(south, 30)
        let half = try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 15,
            lordLongitude: 0, latitude: 45, tropicalOffset: 0, obliquity: 23.4392911111)
        XCTAssertEqual(half, north / 2, accuracy: 1e-10)
        XCTAssertEqual(try SahamaTimingEngine.rightAscension(tropicalLongitude: 90,
            obliquity: 23.4392911111), 90, accuracy: 1e-10)
    }

    func testCircumpolarTableIsUnavailableRatherThanZero() {
        XCTAssertThrowsError(try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 10,
            lordLongitude: 350, latitude: 80, tropicalOffset: 24, obliquity: 23.44)) {
            XCTAssertEqual($0 as? SahamaTimingError, .circumpolarAscension)
        }
    }

    func testSolarDaysFindLongitudeProgressNotCivilDays() throws {
        let date = try SahamaTimingEngine.solarAdvanceDate(start: epoch, degrees: 8) {
            Astro.normalize(359 + $0.timeIntervalSince(self.epoch) / 86400 * 2)
        }
        XCTAssertEqual(date.timeIntervalSince(epoch) / 86400, 4, accuracy: 1e-7)
    }

    func testYadavaSelectsSignNotCalculatedDegree() throws {
        XCTAssertEqual(try SahamaTimingEngine.yadavaTargetSign(sahamaLongitude: 100,
            lordLongitude: 78, sunLongitude: 251.2), 9)
        let context = SahamaChartContext(chart: Chart(julianDay: Ephemeris.julianDay(date: epoch),
            ascendantLongitude: 0, positions: try Ephemeris.positions(julianDay: Ephemeris.julianDay(date: epoch))),
            isDay: true, latitude: 45.45)
        let rows = try SahamaTimingEngine.calculate(sahamaID: "Punya", longitude: 100,
            lordLongitude: 78, context: context)
        XCTAssertEqual(rows.map(\.method), [.kisimaSolarDays, .yadavaSignIngress])
        let yadava = try XCTUnwrap(rows.first { $0.method == .yadavaSignIngress })
        let date = try XCTUnwrap(yadava.date)
        let sun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: date))
        XCTAssertEqual(sun, Double(try XCTUnwrap(yadava.targetSign) * 30), accuracy: 1e-6)
        XCTAssertEqual(yadava.verification, .verified)
        XCTAssertEqual(rows[0].source.id, "hayanaratna-4.7-kisima")
    }

    func testMuddaIsSeparateAndHalfBoundariesAreContinuous() throws {
        let periods = [DashaPeriod(lord: "Mars", start: epoch, end: epoch.addingTimeInterval(10)),
                       DashaPeriod(lord: "Venera", start: epoch.addingTimeInterval(10), end: epoch.addingTimeInterval(20))]
        let rows = SahamaTimingEngine.muddaPeriods(sahamaID: "Punya", lord: "Venera", periods: periods)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].verification, .documentedVariant)
        let halves = try SahamaTimingEngine.annualHalves(start: epoch, end: epoch.addingTimeInterval(100))
        XCTAssertEqual(halves[0].end, halves[1].start)
        XCTAssertEqual(halves[0].end.timeIntervalSince(epoch), 50)
    }

    func testInvalidNumericInputsCannotReachAngleIndexing() {
        XCTAssertThrowsError(try SahamaTimingEngine.yadavaTargetSign(sahamaLongitude: .nan,
            lordLongitude: 1, sunLongitude: 2))
        XCTAssertThrowsError(try SahamaTimingEngine.kisimaObliqueArc(sahamaLongitude: 1,
            lordLongitude: 2, latitude: .nan, tropicalOffset: 0, obliquity: 23.44))
    }
}
