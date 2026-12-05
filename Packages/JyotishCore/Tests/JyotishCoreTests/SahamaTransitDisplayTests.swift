import Foundation
import XCTest
@testable import JyotishCore

final class SahamaTransitDisplayTests: XCTestCase {
    private let epoch = Date(timeIntervalSince1970: 1_767_225_600)

    private func event(_ planet: String, hours: Double,
                       kind: SahamaTransitTargetKind = .annualSahama,
                       angle: Int = 0) throws -> SahamaTransitEvent {
        SahamaTransitEvent(id: "\(planet)/\(hours)",
            target: SahamaTransitTarget(id: "Punya/\(kind.rawValue)", kind: kind, longitude: 100),
            planet: planet, date: epoch.addingTimeInterval(hours * 3600), angle: angle,
            directedAngle: angle, longitude: 100, speed: 1, direction: .direct,
            deviation: 0, nakshatra: try Nakshatra.at(longitude: 100), source: SahamaTransitEngine.source)
    }

    func testIsolatedMoonIsHiddenAndOtherPlanetEventsAreRetained() throws {
        let events = try [event("Saturn", hours: 0), event("Mjesec", hours: 100), event("Sunce", hours: 400)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events).map(\.planet), ["Saturn", "Sunce"])
    }

    func testTwentyFourHoursIsInclusiveOnBothSides() throws {
        for offset in [-24.0, 24.0] {
            let events = try [event("Mjesec", hours: 0), event("Jupiter", hours: offset)]
            XCTAssertEqual(SahamaTransitEngine.displayEvents(events).count, 2)
        }
    }

    func testOneSecondBeyondTwentyFourHoursDoesNotQualify() throws {
        for offset in [-24.0 - 1.0 / 3600, 24.0 + 1.0 / 3600] {
            let events = try [event("Mjesec", hours: 0), event("Jupiter", hours: offset)]
            XCTAssertEqual(SahamaTransitEngine.displayEvents(events).map(\.planet), ["Jupiter"])
        }
    }

    func testMoonEventsCannotCorroborateOneAnotherOrFormAChain() throws {
        XCTAssertTrue(SahamaTransitEngine.displayEvents(try [event("Mjesec", hours: 0), event("Mjesec", hours: 12)]).isEmpty)
        let events = try [event("Sunce", hours: 0), event("Mjesec", hours: 20), event("Mjesec", hours: 40)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events).map(\.id), ["Sunce/0.0", "Mjesec/20.0"])
    }

    func testAnotherTargetAndAspectOfTheSameSahamaCanCorroborateMoon() throws {
        let events = try [event("Mjesec", hours: 0), event("Mars", hours: 12, kind: .natalLord, angle: 90)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events).count, 2)
    }

    func testInputOrderIsPreservedAndEnabledNodesCanCorroborateMoon() throws {
        let events = try [event("Sunce", hours: 100), event("Rahu", hours: -24),
                          event("Mjesec", hours: 0), event("Ketu", hours: 40),
                          event("Saturn", hours: 60), event("Mjesec", hours: 200)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events).map(\.id), Array(events.dropLast()).map(\.id))
    }

    func testEventsOutsideBothDisplayBoundariesCanCorroborateMoonWithoutBeingDisplayed() throws {
        let interval = DateInterval(start: epoch, duration: 10 * 86400)
        let all = try [event("Saturn", hours: -20), event("Mjesec", hours: 1),
                       event("Mjesec", hours: 239), event("Jupiter", hours: 260)]
        var searches: [DateInterval] = []
        let result = try SahamaTransitEngine.displayEvents(interval: interval) { range in
            searches.append(range)
            return all.filter { $0.date >= range.start && $0.date < range.end }
        }
        XCTAssertEqual(result.map(\.id), ["Mjesec/1.0", "Mjesec/239.0"])
        XCTAssertEqual(searches.count, 3)
        XCTAssertEqual(searches[1].start, epoch.addingTimeInterval(-86400))
        XCTAssertEqual(searches[2].end, interval.end.addingTimeInterval(86400))
    }

    func testDisplayClippingKeepsTheOriginalHalfOpenInterval() throws {
        let interval = DateInterval(start: epoch, duration: 86400)
        let all = try [event("Sunce", hours: -1), event("Mjesec", hours: 0), event("Mjesec", hours: 24)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(all, within: interval).map(\.id), ["Mjesec/0.0"])
    }

    func testPaddingDoesNotQueryOutsideBundledEphemerisDates() throws {
        let first = Ephemeris.date(julianDay: Ephemeris.supportedJulianDays.lowerBound)
        let last = Ephemeris.date(julianDay: Ephemeris.supportedJulianDays.upperBound).addingTimeInterval(-1)
        for interval in [DateInterval(start: first, duration: 86400),
                         DateInterval(start: last.addingTimeInterval(-86400), end: last)] {
            var searches: [DateInterval] = []
            _ = try SahamaTransitEngine.displayEvents(interval: interval) { range in
                searches.append(range); return []
            }
            XCTAssertEqual(searches.count, 2)
            XCTAssertTrue(searches.allSatisfy { $0.start >= first && $0.end <= last })
        }
    }
}
