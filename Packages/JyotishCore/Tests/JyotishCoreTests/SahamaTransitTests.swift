import Foundation
import XCTest
@testable import JyotishCore

final class SahamaTransitTests: XCTestCase {
    private let epoch = Date(timeIntervalSince1970: 946728000)

    func testThreeRetrogradeCrossingsAreAllRetained() throws {
        let target = SahamaTransitTarget(id: "Punya/natal", kind: .natalSahama, longitude: 100)
        let events = try SahamaTransitEngine.events(targets: [target], planets: ["Merkur"],
            interval: DateInterval(start: epoch, duration: 6 * 86400)) { name, date in
                let t = date.timeIntervalSince(self.epoch) / 86400
                return PlanetPosition(name: name, longitude: 100 + 0.1 * (t - 1) * (t - 3) * (t - 5),
                                      speed: 0.1 * (3 * t * t - 18 * t + 23))
            }
        XCTAssertEqual(events.count, 3)
        XCTAssertEqual(events.map(\.direction), [.direct, .retrograde, .direct])
        for (event, day) in zip(events, [1.0, 3.0, 5.0]) {
            XCTAssertEqual(event.date.timeIntervalSince(epoch) / 86400, day, accuracy: 1e-6)
            XCTAssertLessThan(event.deviation, 1e-6)
            XCTAssertTrue((1...4).contains(event.nakshatra.pada))
        }
    }

    func testStationTouchIsFoundWithoutSignChange() throws {
        let target = SahamaTransitTarget(id: "Punya/annual", kind: .annualSahama, longitude: 100)
        let events = try SahamaTransitEngine.events(targets: [target], planets: ["Mars"],
            interval: DateInterval(start: epoch, duration: 4 * 86400)) { name, date in
                let t = date.timeIntervalSince(self.epoch) / 86400 - 2.123
                return PlanetPosition(name: name, longitude: 100 + t * t, speed: 2 * t)
            }
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(try XCTUnwrap(events.first).direction, .stationary)
        XCTAssertEqual(try XCTUnwrap(events.first).date.timeIntervalSince(epoch) / 86400, 2.123, accuracy: 1e-6)
    }

    func testAriesWrapAndDirectedAspectBranches() throws {
        let target = SahamaTransitTarget(id: "Punya/monthly", kind: .monthlySahama, longitude: 0)
        let events = try SahamaTransitEngine.events(targets: [target], planets: ["Mjesec"],
            interval: DateInterval(start: epoch, duration: 1.5 * 86400)) { name, date in
                PlanetPosition(name: name, longitude: 359 + date.timeIntervalSince(self.epoch) / 86400,
                               speed: 1)
            }
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].angle, 0)
        XCTAssertEqual(events[0].longitude, 0, accuracy: 1e-7)
        XCTAssertEqual(events[0].date.timeIntervalSince(epoch) / 86400, 1, accuracy: 1e-7)
    }

    func testIntervalEndIsExcludedAndDuplicateSamplesDoNotDuplicateRoot() throws {
        let target = SahamaTransitTarget(id: "Punya/natal", kind: .natalSahama, longitude: 10)
        let events = try SahamaTransitEngine.events(targets: [target], planets: ["Sunce"],
            interval: DateInterval(start: epoch, duration: 86400)) { name, date in
                PlanetPosition(name: name, longitude: 9 + date.timeIntervalSince(self.epoch) / 86400, speed: 1)
            }
        XCTAssertTrue(events.isEmpty)
    }

    func testInvalidTargetsRejected() {
        let invalid = SahamaTransitTarget(id: "Punya", kind: .annualSahama, longitude: .nan)
        XCTAssertThrowsError(try SahamaTransitEngine.events(targets: [invalid], planets: ["Sunce"],
            interval: DateInterval(start: epoch, duration: 86400)) { name, _ in
                PlanetPosition(name: name, longitude: 0, speed: 1)
            })
    }

    func testPermanentlyStationaryPointHasNoUniqueTransitDate() throws {
        let target = SahamaTransitTarget(id: "Punya", kind: .annualSahama, longitude: 100)
        let events = try SahamaTransitEngine.events(targets: [target], planets: ["Mars"],
            interval: DateInterval(start: epoch, duration: 86400)) { name, _ in
                PlanetPosition(name: name, longitude: 100, speed: 0)
            }
        XCTAssertTrue(events.isEmpty)
    }
}
