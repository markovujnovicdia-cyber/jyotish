import XCTest
@testable import JyotishCore

final class NatalYogaTests: XCTestCase {
    private let defaults: [String: Double] = [
        "Sunce": 15, "Mjesec": 75, "Mars": 135, "Merkur": 165,
        "Jupiter": 255, "Venera": 195, "Saturn": 315
    ]

    private func chart(_ overrides: [String: Double] = [:], ascendant: Double = 5) -> Chart {
        let longitudes = defaults.merging(overrides) { _, replacement in replacement }
        let named = longitudes.map { name, longitude in
            (name, PlanetPosition(name: name, longitude: longitude, speed: 1))
        }
        return Chart(julianDay: 2451545, ascendantLongitude: ascendant,
                     positions: Dictionary(uniqueKeysWithValues: named))
    }

    private func ids(_ chart: Chart) throws -> Set<String> {
        Set(try NatalYoga.calculate(chart: chart).map(\.familyID))
    }

    func testInvalidChartInputsThrowBeforeEvaluatingFormations() throws {
        let valid = chart()
        var points = valid.positions
        points.removeValue(forKey: "Jupiter")
        XCTAssertThrowsError(try NatalYoga.calculate(chart: Chart(julianDay: 2451545,
            ascendantLongitude: 5, positions: points))) { error in
            XCTAssertEqual(error as? NatalCalculationError, .missingPlanet("Jupiter"))
        }
        for invalid in [
            PlanetPosition(name: "Mars", longitude: .nan, speed: 1),
            PlanetPosition(name: "Mars", longitude: 5, speed: .infinity),
            PlanetPosition(name: "Venera", longitude: 5, speed: 1)
        ] {
            points = valid.positions
            points["Mars"] = invalid
            XCTAssertThrowsError(try NatalYoga.calculate(chart: Chart(julianDay: 2451545,
                ascendantLongitude: 5, positions: points)))
        }
        XCTAssertThrowsError(try NatalYoga.calculate(chart: Chart(julianDay: 2451545,
            ascendantLongitude: .nan, positions: valid.positions)))
    }

    func testMahapurushaRequiresBothAngularHouseAndDignity() throws {
        let cases = [
            ("ruchaka", "Mars", 0), ("bhadra", "Merkur", 5),
            ("hamsa", "Jupiter", 8), ("malavya", "Venera", 6),
            ("sasa", "Saturn", 10)
        ]
        for (family, planet, ownSign) in cases {
            let longitude = Double(ownSign * 30 + 8)
            XCTAssertTrue(try ids(chart([planet: longitude], ascendant: longitude)).contains(family), family)
            // Same dignity, now in the second house instead of an angle.
            let previousSign = (ownSign + 11) % 12
            XCTAssertFalse(try ids(chart([planet: longitude], ascendant: Double(previousSign * 30 + 5))).contains(family), family)
            // The first house alone does not suffice in the following sign.
            let nextSign = (ownSign + 1) % 12
            let unsuitable = Double(nextSign * 30 + 8)
            XCTAssertFalse(try ids(chart([planet: unsuitable], ascendant: unsuitable)).contains(family), family)
        }
    }

    func testCombustionAndRetrogradeMotionDoNotEraseFormedMahapurusha() throws {
        let base = chart(["Sunce": 7, "Mars": 8])
        var points = base.positions
        points["Mars"] = PlanetPosition(name: "Mars", longitude: 8, speed: -0.5)
        let retrograde = Chart(julianDay: base.julianDay, ascendantLongitude: 5, positions: points)
        XCTAssertTrue(try ids(base).contains("ruchaka"))
        XCTAssertTrue(try ids(retrograde).contains("ruchaka"))
    }

    func testMoonAdjacentFormationsExcludeSunAndNodes() throws {
        let otherPlanets = ["Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        var values = Dictionary(uniqueKeysWithValues: otherPlanets.map { ($0, 65.0) })
        values.merge(["Mjesec": 5, "Sunce": 35, "Rahu": 35, "Ketu": 335]) { _, new in new }
        let excluded = try ids(chart(values))
        XCTAssertTrue(excluded.isDisjoint(with: ["sunapha", "anapha", "durudhara"]))

        values["Mars"] = 35
        let second = try NatalYoga.calculate(chart: chart(values))
        XCTAssertEqual(second.first { $0.familyID == "sunapha" }?.planets, ["Mars"])
        values["Merkur"] = 335
        let both = try NatalYoga.calculate(chart: chart(values))
        XCTAssertEqual(both.first { $0.familyID == "durudhara" }?.planets, ["Mars", "Merkur"])
        XCTAssertFalse(both.contains { ["sunapha", "anapha"].contains($0.familyID) })
    }

    func testSolarAdjacentFormationsExcludeMoonAndNodes() throws {
        let otherPlanets = ["Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        var values = Dictionary(uniqueKeysWithValues: otherPlanets.map { ($0, 65.0) })
        values.merge(["Sunce": 5, "Mjesec": 35, "Rahu": 35, "Ketu": 335]) { _, new in new }
        XCTAssertTrue(try ids(chart(values)).isDisjoint(with: ["vesi", "vosi", "ubhayachari"]))
        values["Mars"] = 35
        values["Merkur"] = 335
        let found = try NatalYoga.calculate(chart: chart(values))
        XCTAssertEqual(found.first { $0.familyID == "vesi" }?.planets, ["Mars"])
        XCTAssertEqual(found.first { $0.familyID == "vosi" }?.planets, ["Merkur"])
        XCTAssertEqual(found.first { $0.familyID == "ubhayachari" }?.planets, ["Mars", "Merkur"])
    }

    func testKemadrumaIsOmittedWhenCancelled() throws {
        var isolated = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 125.0) })
        isolated["Mjesec"] = 65
        XCTAssertTrue(try ids(chart(isolated)).contains("kemadruma"))
        isolated["Sunce"] = 155
        XCTAssertTrue(try ids(chart(isolated)).contains("kemadruma"))
        isolated["Mars"] = 95
        XCTAssertFalse(try ids(chart(isolated)).contains("kemadruma"))
        isolated["Mars"] = 65
        XCTAssertFalse(try ids(chart(isolated)).contains("kemadruma"))
    }

    func testNoUnsupportedCancellationOrWealthClaim() throws {
        let result = try ids(chart(["Mjesec": 215, "Mars": 8]))
        XCTAssertTrue(result.isDisjoint(with: NatalYoga.unconfirmed))
    }

    func testDistinctInstancesAndStableSummary() throws {
        let together = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { ($0, 125.0) })
        let raw = try NatalYoga.calculate(chart: chart(together))
        XCTAssertEqual(Set(raw.map(\.id)).count, raw.count)
        XCTAssertTrue(raw.allSatisfy { NatalYoga.sources[$0.familyID] != nil })
        let summary = NatalYoga.summary(raw)
        XCTAssertEqual(NatalYoga.summary(raw), summary)
        XCTAssertEqual(Set(summary.map(\.familyID)).count, summary.count)
        XCTAssertEqual(summary.map(\.familyID), raw.reduce(into: [String]()) { families, item in
            if !families.contains(item.familyID) { families.append(item.familyID) }
        })
        for row in summary {
            XCTAssertEqual(Set(row.planets), Set(raw.filter { $0.familyID == row.familyID }.flatMap(\.planets)))
            XCTAssertEqual(row.id, row.familyID)
        }
    }

    func testMeaningsRemainVeryShortAcrossActiveFamilies() throws {
        for rotation in 0..<12 {
            let spread = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.enumerated().map { index, planet in
                (planet, Double(((rotation + index * 2) % 12) * 30 + 5 + index))
            })
            for ascendant in [5.0, 95, 185, 275] {
                for row in try NatalYoga.summary(NatalYoga.calculate(chart: chart(spread, ascendant: ascendant))) {
                    XCTAssertTrue((2...6).contains(row.meaning.split(whereSeparator: \.isWhitespace).count), row.familyID)
                    XCTAssertFalse(row.name.isEmpty)
                }
            }
        }
    }
}
