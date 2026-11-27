import Foundation
import XCTest
@testable import JyotishCore

final class TajikaReportTests: XCTestCase {
    private func synthetic(_ overrides: [String: Double], speed: Double = 1) -> [String: PlanetPosition] {
        Dictionary(uniqueKeysWithValues: Tajika.planets.map { name in
            (name, PlanetPosition(name: name, longitude: overrides[name] ?? 340, speed: speed))
        })
    }

    private func pair(_ names: [String]) -> String { names.sorted().joined(separator: "/") }

    private func pairs(_ report: [TajikaYogaGroup], name: String) -> Set<String> {
        Set(report.first(where: { $0.name == name })?.formations.map { pair($0.pair) } ?? [])
    }

    private func annualReference() throws -> AnnualResult {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Annual.calculate(
            birthDate: birth, latitude: 45.45, longitude: 16.0 + 22.0 / 60,
            year: 2026, birthTimeZone: try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb")),
            tajikaConvention: .longitudeBothOrbs, nodeConvention: .meanTropicalTrueAyanamsa,
            timeConvention: .historical2019Forecast
        )
    }

    func testAnnualReportCollectsAllPDFIthasalaIsaraphaAndManauPairs() throws {
        // External pair lists are transcribed from the user's PL9 tajika.pdf;
        // this does not assert that every other supported predicate matches PL9.
        let annual = try annualReference()
        let report = try Tajika.activeYogas(positions: annual.chart.positions, ascendantSign: annual.chart.ascendantSign)
        let applying: Set<String> = [
            pair(["Merkur", "Sunce"]), pair(["Merkur", "Mars"]), pair(["Merkur", "Saturn"]),
            pair(["Sunce", "Mars"]), pair(["Sunce", "Saturn"]), pair(["Mjesec", "Jupiter"])
        ]
        let separating: Set<String> = [
            pair(["Mjesec", "Venera"]), pair(["Merkur", "Jupiter"]), pair(["Sunce", "Jupiter"])
        ]
        let manau: Set<String> = [
            pair(["Merkur", "Sunce"]), pair(["Merkur", "Mars"]), pair(["Merkur", "Saturn"]),
            pair(["Sunce", "Mars"]), pair(["Sunce", "Saturn"])
        ]
        XCTAssertEqual(pairs(report, name: "Ithasala"), applying)
        XCTAssertEqual(pairs(report, name: "Isarapha"), separating)
        XCTAssertEqual(pairs(report, name: "Manau"), manau)
        XCTAssertEqual(report.first(where: { $0.name == "Ithasala" })?.formations.count, 6)
        XCTAssertEqual(report.first(where: { $0.name == "Isarapha" })?.formations.count, 3)
        XCTAssertEqual(report.first(where: { $0.name == "Manau" })?.formations.count, 5)
        for group in report {
            XCTAssertFalse(group.formations.isEmpty)
            XCTAssertEqual(Set(group.formations.map(\.id)).count, group.formations.count)
            for formation in group.formations {
                XCTAssertEqual(Set(formation.participants).count, formation.participants.count)
                XCTAssertTrue(formation.participants.allSatisfy { Tajika.planets.contains($0) })
            }
        }
    }

    func testMonthlyReportUsesEachMonthsOwnPlanetPositions() throws {
        let annual = try annualReference()
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let natalSun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birth),
                                                 timeConvention: .historical2019Forecast)
        let months = try Annual.masa(
            natalSunLongitude: natalSun, annualJulianDay: annual.chart.julianDay,
            latitude: 45.45, longitude: 16.0 + 22.0 / 60,
            nodeConvention: .meanTropicalTrueAyanamsa, timeConvention: .historical2019Forecast
        )
        XCTAssertEqual(months.count, 12)
        let annualReport = try Tajika.activeYogas(positions: annual.chart.positions,
                                                  ascendantSign: annual.chart.ascendantSign)
        var reports: [[TajikaYogaGroup]] = []
        for month in months {
            let report = try Tajika.activeYogas(positions: month.chart.positions,
                                                ascendantSign: month.chart.ascendantSign)
            reports.append(report)
            let applying = try Tajika.ithasala(positions: month.chart.positions, aspectConvention: .longitudeBothOrbs)
            let separating = try Tajika.isarapha(positions: month.chart.positions, aspectConvention: .longitudeBothOrbs)
            XCTAssertEqual(pairs(report, name: "Ithasala"), Set(applying.map { pair([$0.planetA, $0.planetB]) }))
            XCTAssertEqual(pairs(report, name: "Isarapha"), Set(separating.map { pair([$0.planetA, $0.planetB]) }))
        }
        XCTAssertEqual(reports.first, annualReport)
        XCTAssertTrue(reports.dropFirst().contains(where: { $0 != annualReport }))
    }

    func testUnvalidatedTransferKernelIsNotPresentedAsAConfirmedPLYoga() throws {
        let positions = synthetic([
            "Mjesec": 60, "Merkur": 62, "Venera": 58, "Sunce": 60,
            "Mars": 0, "Jupiter": 300, "Saturn": 150
        ])
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        let legacy = try Tajika.karyeshaYogas(
            lagnesha: "Mars", karyesha: "Saturn", positions: positions, ascendantSign: 0,
            speedConvention: .ephemeris, aspectConvention: .longitudeBothOrbs
        )
        XCTAssertTrue(try XCTUnwrap(legacy.first(where: { $0.name == "Nakta" })).found)
        XCTAssertFalse(report.contains(where: { ["Nakta", "Yamaya"].contains($0.name) }))
        XCTAssertTrue(Tajika.chartWideYogaLimitations.contains("Nakta"))
        XCTAssertTrue(Tajika.chartWideYogaLimitations.contains("Yamaya"))
    }

    func testKambulaRequiresAnApplyingMoonContactWithOneOfTheApplyingPair() throws {
        var positions = synthetic(["Mjesec": 355, "Sunce": 0, "Mars": 5])
        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 355, speed: 13)
        positions["Sunce"] = PlanetPosition(name: "Sunce", longitude: 0, speed: 1)
        positions["Mars"] = PlanetPosition(name: "Mars", longitude: 5, speed: 0.5)
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        let formation = try XCTUnwrap(report.first(where: { $0.name == "Kambula" })?.formations.first(where: {
            pair($0.pair) == pair(["Sunce", "Mars"])
        }))
        XCTAssertEqual(formation.helpers, ["Mjesec"])
        XCTAssertEqual(Set(formation.participants), Set(["Sunce", "Mars", "Mjesec"]))

        positions["Mjesec"] = PlanetPosition(name: "Mjesec", longitude: 10, speed: 13)
        let separatingMoon = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        XCTAssertFalse(pairs(separatingMoon, name: "Kambula").contains(pair(["Sunce", "Mars"])))
    }

    func testBlockersAreAggregatedWithoutRepeatingThePairOrItsMembers() throws {
        var positions = synthetic([
            "Mjesec": 220, "Merkur": 10, "Venera": 255, "Sunce": 15,
            "Mars": 100, "Jupiter": 300, "Saturn": 190
        ])
        positions["Merkur"] = PlanetPosition(name: "Merkur", longitude: 10, speed: 1.2)
        positions["Sunce"] = PlanetPosition(name: "Sunce", longitude: 15, speed: 0.986)
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        let manau = try XCTUnwrap(report.first(where: { $0.name == "Manau" }))
        let formation = try XCTUnwrap(manau.formations.first(where: { pair($0.pair) == pair(["Merkur", "Sunce"]) }))
        XCTAssertEqual(formation.helpers, ["Mars", "Saturn"])
        XCTAssertEqual(formation.participants.count, 4)

        positions["Mars"] = PlanetPosition(name: "Mars", longitude: 15, speed: 0.524)
        let withPairMalefic = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        let pairFormation = try XCTUnwrap(withPairMalefic.first(where: { $0.name == "Manau" })?.formations.first(where: {
            pair($0.pair) == pair(["Merkur", "Mars"])
        }))
        XCTAssertFalse(pairFormation.helpers.contains("Mars"))
        XCTAssertEqual(Set(pairFormation.participants).count, pairFormation.participants.count)
    }

    func testGlobalConditionsAppearOnceAndFalseConditionsProduceNoRows() throws {
        let angular = synthetic([:], speed: 0)
        let global = try Tajika.activeYogas(positions: angular, ascendantSign: 11)
        // All default longitudes are 340° in Pisces, the first house here.
        let ishkavala = try XCTUnwrap(global.first(where: { $0.name == "Ishkavala" }))
        XCTAssertEqual(ishkavala.formations.count, 1)
        XCTAssertTrue(ishkavala.formations[0].pair.isEmpty)
        XCTAssertTrue(ishkavala.formations[0].helpers.isEmpty)
        XCTAssertEqual(ishkavala.formations[0].participants, Tajika.planets)

        // Every pair is an exact conjunction/sextile and stationary. Mixed
        // first/third houses prevent either global concentration condition.
        let quiet = synthetic([
            "Mjesec": 0, "Merkur": 0, "Venera": 0, "Sunce": 60,
            "Mars": 60, "Jupiter": 60, "Saturn": 60
        ], speed: 0)
        XCTAssertTrue(try Tajika.activeYogas(positions: quiet, ascendantSign: 0).isEmpty)
    }

    func testQuestionLordPredicatesAreNotInferredFromArbitraryPairs() throws {
        var positions = synthetic(["Merkur": 89, "Sunce": 94])
        positions["Merkur"] = PlanetPosition(name: "Merkur", longitude: 89, speed: 1.2)
        positions["Sunce"] = PlanetPosition(name: "Sunce", longitude: 94, speed: 0.986)
        let selectedPair = try Tajika.karyeshaYogas(
            lagnesha: "Merkur", karyesha: "Sunce", positions: positions, ascendantSign: 0,
            speedConvention: .ephemeris, aspectConvention: .longitudeBothOrbs
        )
        XCTAssertTrue(try XCTUnwrap(selectedPair.first(where: { $0.name == "Tambira" })).found)
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        XCTAssertTrue(report.allSatisfy { !Tajika.chartWideYogaLimitations.contains($0.name) })
    }

    func testExactDirectAspectDoesNotBecomeTransferYogaInTheChartReport() throws {
        let positions = synthetic(["Mjesec": 60, "Merkur": 0, "Sunce": 0])
        let selectedPair = try Tajika.karyeshaYogas(
            lagnesha: "Merkur", karyesha: "Sunce", positions: positions, ascendantSign: 0,
            speedConvention: .ephemeris, aspectConvention: .longitudeBothOrbs
        )
        XCTAssertTrue(try XCTUnwrap(selectedPair.first(where: { $0.name == "Nakta" })).found)
        let report = try Tajika.activeYogas(positions: positions, ascendantSign: 0)
        XCTAssertFalse(pairs(report, name: "Nakta").contains(pair(["Merkur", "Sunce"])))
        XCTAssertFalse(pairs(report, name: "Yamaya").contains(pair(["Merkur", "Sunce"])))
    }

    func testDictionaryOrderAndNonClassicalNodesDoNotChangeReport() throws {
        let annual = try annualReference()
        let original = try Tajika.activeYogas(positions: annual.chart.positions, ascendantSign: annual.chart.ascendantSign)
        let reordered = Dictionary(uniqueKeysWithValues: Tajika.planets.reversed().map { ($0, annual.chart.positions[$0]!) })
        XCTAssertEqual(try Tajika.activeYogas(positions: reordered, ascendantSign: annual.chart.ascendantSign), original)
    }

    func testInvalidOrIncompleteChartsThrowInsteadOfReturningAnEmptyReport() throws {
        XCTAssertThrowsError(try Tajika.activeYogas(positions: [:], ascendantSign: 0))
        let positions = synthetic([:])
        XCTAssertThrowsError(try Tajika.activeYogas(positions: positions, ascendantSign: 12))
        var invalid = positions
        invalid["Merkur"] = PlanetPosition(name: "Merkur", longitude: 10, speed: .nan)
        XCTAssertThrowsError(try Tajika.activeYogas(positions: invalid, ascendantSign: 0))
        invalid["Merkur"] = PlanetPosition(name: "Venera", longitude: 10, speed: 1)
        XCTAssertThrowsError(try Tajika.activeYogas(positions: invalid, ascendantSign: 0))
    }
}
