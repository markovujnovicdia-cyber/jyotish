import Foundation
import XCTest
@testable import JyotishCore

final class PlanetaryStrengthTests: XCTestCase {
    private func synthetic(_ overrides: [String: Double], ascendant: Double = 0) -> Chart {
        let positions = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { name in
            (name, PlanetPosition(name: name, longitude: overrides[name] ?? 340, speed: 1))
        })
        return Chart(julianDay: 2451545, ascendantLongitude: ascendant, positions: positions)
    }

    private func annualReference() throws -> AnnualResult {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        return try Annual.calculate(
            birthDate: birth, latitude: 45.45, longitude: 16.0 + 22.0 / 60,
            year: 2026, birthTimeZone: try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb")),
            timeConvention: .currentSwiss
        )
    }

    func testAllComponentsAtTwoDegreesAriesByDay() throws {
        // HR 2.5/2.9. Mars rules sign, face and ninth. Jupiter rules the term.
        // All seven occupy house 1. Conjunction gives one quarter to non-owners.
        let chart = synthetic(Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0,2.0) }))
        let rows = try PlanetaryStrength.calculate(chart:chart, isDaytime:true)
        XCTAssertEqual(rows.map(\.planet), PlanetaryStrength.planets)
        for (i,row) in rows.enumerated() {
            let b = row.panchavargiya
            let u = [172.0,149,116,17,87,175,18][i]/9
            let mars = i == 2, jupiter = i == 4
            XCTAssertEqual(b.kshetra, mars ? 30 : 7.5)
            XCTAssertEqual(b.uchcha, u, accuracy:1e-10)
            XCTAssertEqual(b.hadda, jupiter ? 15 : 3.75)
            XCTAssertEqual(b.drekkana, mars ? 10 : 2.5)
            XCTAssertEqual(b.navamsa, mars ? 5 : 1.25)
            XCTAssertEqual(b.total, (u + (mars ? 45 : 11.25) + (jupiter ? 15 : 3.75))/4, accuracy:1e-10)
            let h = row.harsha
            XCTAssertEqual(h.first, i == 3 ? 5 : 0)
            XCTAssertEqual(h.second, [0,2].contains(i) ? 5 : 0)
            XCTAssertEqual(h.third, [0,2,4].contains(i) ? 0 : 5)
            XCTAssertEqual(h.fourth, [0,2,4].contains(i) ? 5 : 0)
            XCTAssertEqual(h.total, [10,5,10,10,5,5,5][i])
        }
    }

    func testAnnualCandidatesUseTheSameCorrectedPanchavargiyaAsTheStrengthReport() throws {
        let annual = try annualReference()
        let rows = try PlanetaryStrength.calculate(chart: annual.chart, isDaytime: annual.isDay)
        for candidate in annual.varsheshwara.candidates {
            let row = try XCTUnwrap(rows.first(where: { $0.planet == candidate.planet }))
            XCTAssertEqual(candidate.bala, row.panchavargiya)
        }
        XCTAssertEqual(annual.varsheshwara.winner?.strengthScore, annual.varsheshwara.candidates.filter(\.aspectsAscendant).map { $0.bala.total }.max())
    }

    func testMonthlyStrengthRowsUseTheSameConventionAsTheirCandidateScores() throws {
        let annual = try annualReference()
        let sun = try XCTUnwrap(annual.chart.positions["Sunce"]?.longitude)
        let months = try Annual.masa(
            natalSunLongitude: sun, annualJulianDay: annual.chart.julianDay,
            latitude: 45.45, longitude: 16.0 + 22.0 / 60,
            nodeConvention: .swissSidereal, timeConvention: .currentSwiss,
            annualContext: annual
        )
        XCTAssertEqual(months.count, 12)
        for month in months {
            let daylight = try Ephemeris.isDaytime(julianDay: month.chart.julianDay, latitude: 45.45,
                                                   longitude: 16.0 + 22.0 / 60,
                                                   timeConvention: .currentSwiss)
            let rows = try PlanetaryStrength.calculate(chart: month.chart, isDaytime: daylight)
            XCTAssertEqual(rows.count, 7)
            for candidate in try XCTUnwrap(month.monthLord).candidates {
                XCTAssertEqual(candidate.bala, try XCTUnwrap(rows.first(where: { $0.planet == candidate.planet })).panchavargiya)
            }
            for row in rows {
                XCTAssertTrue((0...60).contains(row.uchchaBala))
                XCTAssertTrue((0...20).contains(row.panchavargiya.total))
                XCTAssertTrue((0...20).contains(row.harsha.total))
            }
        }
    }

    func testTajikaFriendshipDependsOnTheCurrentChartNotNaturalFriendLists() throws {
        for (jupiter, expected) in [(122.0, 22.5), (342.0, 7.5), (92.0, 15.0)] {
            let chart = synthetic(["Merkur": 248, "Jupiter": jupiter])
            let actual = try PlanetaryStrength.panchavargiya(planet: "Merkur", positions: chart.positions)
            XCTAssertEqual(actual.kshetra, expected)
        }
    }

    func testHaddaBoundaryStartsNewTerm() throws {
        let base = ["Jupiter": 122.0, "Saturn": 342.0]
        for (longitude, expected) in [(115.999999, 7.5), (116.0, 11.25), (116.000001, 11.25)] {
            var values = base
            values["Mjesec"] = longitude
            let chart = synthetic(values)
            XCTAssertEqual(try PlanetaryStrength.panchavargiya(planet: "Mjesec", positions: chart.positions).hadda, expected)
        }
        for (longitude, expected) in [(43.999999, 15.0), (44.0, 3.75), (44.000001, 3.75),
                                       (65.999999, 15.0), (66.0, 3.75), (66.000001, 3.75)] {
            var values = base
            values["Merkur"] = longitude
            let chart = synthetic(values)
            XCTAssertEqual(try PlanetaryStrength.panchavargiya(planet: "Merkur", positions: chart.positions).hadda, expected)
        }
    }

    func testChaldeanFacesContinueAcrossDecansAndSignBoundaries() throws {
        for (longitude, expected) in [(249.999999, 10.0), (250.0, 5.0), (29.999999, 2.5), (30.0, 10.0)] {
            let chart = synthetic(["Merkur": longitude, "Mjesec": 116, "Venera": 204])
            let bala = try PlanetaryStrength.panchavargiya(planet: "Merkur", positions: chart.positions)
            XCTAssertEqual(bala.drekkana, expected, "Mercury at \(longitude)")
        }
    }

    func testHarshaJoyHousesGenderAndDayNightComponents() throws {
        let chart = synthetic(["Sunce": 240, "Mjesec": 60, "Mars": 150, "Merkur": 0,
                               "Jupiter": 300, "Venera": 120, "Saturn": 330])
        let day = try PlanetaryStrength.calculate(chart: chart, isDaytime: true)
        let night = try PlanetaryStrength.calculate(chart: chart, isDaytime: false)
        XCTAssertEqual(day.map { $0.harsha.first }, [5,5,5,5,5,5,5])
        XCTAssertEqual(day.map { $0.harsha.third }, [0,5,5,5,5,0,0])
        XCTAssertEqual(day.map { $0.harsha.fourth }, [5,0,5,0,5,0,0])
        XCTAssertEqual(night.map { $0.harsha.fourth }, [0,5,0,5,0,5,5])
        for (a, b) in zip(day, night) {
            XCTAssertEqual(a.harsha.first, b.harsha.first)
            XCTAssertEqual(a.harsha.second, b.harsha.second)
            XCTAssertEqual(a.harsha.third, b.harsha.third)
            XCTAssertEqual(a.panchavargiya, b.panchavargiya)
        }
    }

    func testNatalUchchaScaleAndOwnExaltationFlagsAreNotFabricatedShadbalaTotals() throws {
        let exalted = try PlanetaryStrength.calculate(chart: synthetic(["Sunce": 10, "Merkur": 165], ascendant: 150), isDaytime: false)
        let sun = try XCTUnwrap(exalted.first(where: { $0.planet == "Sunce" }))
        let mercury = try XCTUnwrap(exalted.first(where: { $0.planet == "Merkur" }))
        XCTAssertEqual(sun.uchchaBala, 60)
        XCTAssertTrue(sun.isExalted)
        XCTAssertFalse(sun.isOwnSign || sun.isDebilitated)
        XCTAssertEqual(mercury.uchchaBala, 60)
        XCTAssertTrue(mercury.isOwnSign && mercury.isExalted)
        XCTAssertEqual(mercury.harsha.second, 5) // Own+exalted earns one component, not two.
        XCTAssertEqual(mercury.harsha.total, 20)
        let fallen = try PlanetaryStrength.calculate(chart: synthetic(["Sunce": 190, "Merkur": 345]), isDaytime: true)
        for name in ["Sunce", "Merkur"] {
            let row = try XCTUnwrap(fallen.first(where: { $0.planet == name }))
            XCTAssertEqual(row.uchchaBala, 0)
            XCTAssertTrue(row.isDebilitated)
            XCTAssertFalse(row.isExalted || row.isOwnSign)
        }
    }

    func testElectionUsesUnroundedChartStrength() throws {
        let annual = try annualReference()
        let original = try Varsheshwara.calculate(natalAscendantSign: 11, munthaSign: 1,
                                                  chart: annual.chart, isDaytime: annual.isDay)
        for candidate in original.candidates {
            XCTAssertEqual(candidate.bala, try PlanetaryStrength.panchavargiya(planet: candidate.planet, positions: annual.chart.positions))
            XCTAssertEqual(candidate.strengthScore, candidate.bala.total)
        }
    }

    func testStrengthRequiresFiniteCompleteClassicalPositionsAndExcludesNodes() throws {
        let good = synthetic([:])
        XCTAssertThrowsError(try PlanetaryStrength.calculate(
            chart: Chart(julianDay: 2451545, ascendantLongitude: 0, positions: [:]), isDaytime: true
        ))
        XCTAssertThrowsError(try PlanetaryStrength.panchavargiya(planet: "Rahu", positions: good.positions))
        var invalid = good.positions
        invalid["Merkur"] = PlanetPosition(name: "Merkur", longitude: 10, speed: .nan)
        XCTAssertThrowsError(try PlanetaryStrength.calculate(
            chart: Chart(julianDay: 2451545, ascendantLongitude: 0, positions: invalid), isDaytime: true
        ))
        var withNodes = good.positions
        withNodes["Rahu"] = PlanetPosition(name: "Rahu", longitude: 10, speed: -0.05)
        withNodes["Ketu"] = PlanetPosition(name: "Ketu", longitude: 190, speed: -0.05)
        XCTAssertEqual(try PlanetaryStrength.calculate(chart: good, isDaytime: true),
                       try PlanetaryStrength.calculate(chart: Chart(julianDay: 2451545, ascendantLongitude: 0, positions: withNodes), isDaytime: true))
    }
}
