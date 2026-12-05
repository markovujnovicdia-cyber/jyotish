import Foundation
import XCTest
@testable import JyotishCore

final class SahamaTransitDisplayTests: XCTestCase {
    private let epoch = Date(timeIntervalSince1970: 1_767_225_600)

    private func event(_ planet: String, hours: Double) throws -> SahamaTransitEvent {
        SahamaTransitEvent(id: "\(planet)/\(hours)",
            target: SahamaTransitTarget(id: "Punya/annual", kind: .annualSahama, longitude: 100),
            planet: planet, date: epoch.addingTimeInterval(hours * 3600), angle: 0,
            directedAngle: 0, longitude: 100, speed: 1, direction: .direct,
            deviation: 0, nakshatra: try Nakshatra.at(longitude: 100), source: SahamaTransitEngine.source)
    }

    func testNonRulerMoonIsHiddenEvenWithSimultaneousOtherTransits() throws {
        let events = try [event("Sunce", hours: 0), event("Mjesec", hours: 0), event("Merkur", hours: 0)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events, sahamaLord: "Venera").map(\.planet), ["Sunce", "Merkur"])
    }

    func testRulerMoonIsRetainedWithoutAnyOtherPlanetOrTimeCoincidence() throws {
        let events = try [event("Mjesec", hours: 0), event("Mjesec", hours: 100)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events, sahamaLord: "Mjesec").map(\.id), events.map(\.id))
    }

    func testMissingRulerDoesNotEnableMoon() throws {
        let events = try [event("Mjesec", hours: 0), event("Saturn", hours: 12)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events, sahamaLord: nil).map(\.planet), ["Saturn"])
    }

    func testOtherPlanetsAndNodesKeepTheirOriginalOrdering() throws {
        let events = try [event("Rahu", hours: 100), event("Venera", hours: -24),
                          event("Mjesec", hours: 0), event("Ketu", hours: 40), event("Saturn", hours: 60)]
        let expected = [events[0], events[1], events[3], events[4]]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events, sahamaLord: "Mars").map(\.id), expected.map(\.id))
    }

    func testRulerMoonStillRespectsTheOriginalHalfOpenDisplayInterval() throws {
        let interval = DateInterval(start: epoch, duration: 86400)
        let events = try [event("Mjesec", hours: -1), event("Mjesec", hours: 0),
                          event("Mjesec", hours: 24), event("Sunce", hours: 24)]
        XCTAssertEqual(SahamaTransitEngine.displayEvents(events, sahamaLord: "Mjesec", within: interval).map(\.id), ["Mjesec/0.0"])
    }

    func testSwissQueryIncludesMoonOnlyForTheSelectedSahamaRuler() throws {
        let interval = DateInterval(start: epoch, duration: 30 * 86400)
        // Cancer 10° is ruled by the Moon; Aries 10° is ruled by Mars.
        let lunar = SahamaTransitTarget(id: "lunar", kind: .annualSahama, longitude: 100)
        let martial = SahamaTransitTarget(id: "martial", kind: .annualSahama, longitude: 10)
        let lunarEvents = try SahamaTransitEngine.displayEvents(targets: [lunar], interval: interval,
            sahamaLord: "Mjesec", includeNodes: true)
        XCTAssertTrue(lunarEvents.contains { $0.planet == "Mjesec" })
        let martialEvents = try SahamaTransitEngine.displayEvents(targets: [martial], interval: interval,
            sahamaLord: "Mars", includeNodes: true)
        XCTAssertFalse(martialEvents.contains { $0.planet == "Mjesec" })
        // The unfiltered astronomical API remains intact and every other
        // planet has the same event identities, times and ordering.
        let raw = try SahamaTransitEngine.events(targets: [martial], interval: interval, includeNodes: true)
        XCTAssertTrue(raw.contains { $0.planet == "Mjesec" })
        XCTAssertEqual(martialEvents.map(\.id), raw.filter { $0.planet != "Mjesec" }.map(\.id))
    }
}
