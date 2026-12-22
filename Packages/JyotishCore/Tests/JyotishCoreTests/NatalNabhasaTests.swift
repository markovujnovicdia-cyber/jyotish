import XCTest
@testable import JyotishCore

final class NatalNabhasaTests: XCTestCase {
    private let seven = PlanetaryStrength.planets

    private func positions(houses: [Int], ascendant: Int = 0) -> [String: PlanetPosition] {
        Dictionary(uniqueKeysWithValues: zip(seven, houses).enumerated().map { index, pair in
            let sign = (ascendant + pair.1 - 1) % 12
            return (pair.0, PlanetPosition(name: pair.0, longitude: Double(sign * 30 + 5 + index), speed: 1))
        })
    }
    private func results(houses: [Int], ascendant: Int = 0) -> [NatalYogaResult] {
        NatalNabhasa.evaluate(positions: positions(houses: houses, ascendant: ascendant), ascendantSign: ascendant)
    }
    private func ids(_ results: [NatalYogaResult]) -> Set<String> { Set(results.map(\.id)) }

    func testNodesDoNotChangeAshrayaOrSankhyaClassification() {
        var points = positions(houses: [3, 3, 3, 3, 3, 3, 3])
        let expected = ids(NatalNabhasa.evaluate(positions: points, ascendantSign: 0))
        XCTAssertEqual(expected, ["nala"])
        points["Rahu"] = PlanetPosition(name: "Rahu", longitude: 5, speed: -0.05)
        points["Ketu"] = PlanetPosition(name: "Ketu", longitude: 185, speed: -0.05)
        XCTAssertEqual(ids(NatalNabhasa.evaluate(positions: points, ascendantSign: 0)), expected)
    }

    func testMalaAllowsOtherPlanetsOutsideAnglesButKamalaDoesNot() {
        // The four source-default benefics occupy all four angles; the three
        // malefics occupy Gemini. This is the original Python fixture.
        let points: [String: PlanetPosition] = [
            "Sunce": .init(name: "Sunce", longitude: 65, speed: 1),
            "Mjesec": .init(name: "Mjesec", longitude: 275, speed: 1),
            "Mars": .init(name: "Mars", longitude: 65, speed: 1),
            "Merkur": .init(name: "Merkur", longitude: 185, speed: 1),
            "Jupiter": .init(name: "Jupiter", longitude: 5, speed: 1),
            "Venera": .init(name: "Venera", longitude: 95, speed: 1),
            "Saturn": .init(name: "Saturn", longitude: 65, speed: 1)
        ]
        let found = ids(NatalNabhasa.evaluate(positions: points, ascendantSign: 0))
        XCTAssertTrue(found.contains("mala_yoga"))
        XCTAssertFalse(found.contains("kamala_yoga"))
        XCTAssertFalse(found.contains("sarpa_yoga"))
    }

    func testSpecificVajraAndYavaSuppressGenericKamala() {
        // Planet order: Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn.
        let vajra = ids(results(houses: [4, 1, 4, 7, 1, 7, 10]))
        XCTAssertTrue(vajra.contains("vajra_yoga"))
        XCTAssertFalse(vajra.contains("yava_yoga"))
        XCTAssertFalse(vajra.contains("kamala_yoga"))
        let yava = ids(results(houses: [1, 4, 7, 4, 10, 10, 7]))
        XCTAssertTrue(yava.contains("yava_yoga"))
        XCTAssertFalse(yava.contains("vajra_yoga"))
        XCTAssertFalse(yava.contains("kamala_yoga"))
        let mixed = ids(results(houses: [4, 1, 10, 4, 1, 7, 7]))
        XCTAssertTrue(mixed.contains("kamala_yoga"))
        XCTAssertFalse(mixed.contains("mala_yoga"))
        XCTAssertFalse(mixed.contains("sarpa_yoga"))
    }

    func testConfinementAndConsecutivePatternsIncludeTheZodiacWrap() {
        let cases: [(String, [Int])] = [
            ("gada_yoga", [10, 1, 10, 1, 10, 1, 10]),
            ("sakata_yoga", [1, 7, 1, 7, 1, 7, 1]),
            ("vihaga_yoga", [4, 10, 4, 10, 4, 10, 4]),
            ("sringataka_yoga", [1, 5, 9, 1, 5, 9, 1]),
            ("hala_yoga", [2, 6, 10, 2, 6, 10, 2]),
            ("vapi_yoga", [2, 5, 8, 11, 2, 5, 8]),
            ("yupa_yoga", [1, 2, 3, 4, 1, 2, 3]),
            ("sara_yoga", [4, 5, 6, 7, 4, 5, 6]),
            ("sakti_yoga", [7, 8, 9, 10, 7, 8, 9]),
            ("danda_yoga", [10, 11, 12, 1, 10, 11, 12]),
            ("nauka_yoga", [1, 2, 3, 4, 5, 6, 7]),
            ("kuta_yoga", [4, 5, 6, 7, 8, 9, 10]),
            ("chatra_yoga", [7, 8, 9, 10, 11, 12, 1]),
            ("chapa_yoga", [10, 11, 12, 1, 2, 3, 4]),
            ("ardhachandra_yoga", [2, 3, 4, 5, 6, 7, 8]),
            ("chakra_yoga", [1, 3, 5, 7, 9, 11, 1]),
            ("samudra_yoga", [2, 4, 6, 8, 10, 12, 2])
        ]
        for (expected, houses) in cases {
            XCTAssertTrue(ids(results(houses: houses, ascendant: 11)).contains(expected), expected)
        }
        let named = ids(results(houses: [10, 11, 12, 1, 2, 3, 4]))
        XCTAssertTrue(named.contains("chapa_yoga"))
        XCTAssertFalse(named.contains("ardhachandra_yoga"))
    }

    func testEveryRequiredHouseMustBeOccupiedRatherThanOnlyConfined() {
        let oneHouse = ids(results(houses: [1, 1, 1, 1, 1, 1, 1]))
        XCTAssertFalse(oneHouse.contains("sringataka_yoga"))
        XCTAssertFalse(oneHouse.contains("yupa_yoga"))
        let missingSeventh = ids(results(houses: [1, 2, 3, 4, 5, 6, 6]))
        XCTAssertFalse(missingSeventh.contains("nauka_yoga"))
        XCTAssertFalse(missingSeventh.contains("ardhachandra_yoga"))
        let missingOddHouse = ids(results(houses: [1, 3, 5, 7, 9, 9, 1]))
        XCTAssertFalse(missingOddHouse.contains("chakra_yoga"))
    }

    func testSankhyaIsExclusiveAndMeaningsStayBrief() {
        for distinct in 1...7 {
            let found = results(houses: (0..<7).map { $0 % distinct + 1 })
            XCTAssertEqual(found.filter(\.isBaseClassification).count, found.contains(where: { !$0.isBaseClassification }) ? 0 : 1)
            XCTAssertEqual(Set(found.map(\.id)).count, found.count)
            for result in found {
                XCTAssertTrue((2...6).contains(result.meaning.split(separator: " ").count), result.id)
                XCTAssertEqual(result.isBaseClassification, NatalNabhasa.sankhyaIDs.contains(result.id))
                XCTAssertEqual(result.reference, "Lagna")
            }
        }
    }

    func testHousePatternsUseTheActualAscendantAndContextWrapper() throws {
        let points = positions(houses: [1, 4, 1, 4, 1, 4, 1])
        XCTAssertTrue(ids(NatalNabhasa.evaluate(positions: points, ascendantSign: 0)).contains("gada_yoga"))
        XCTAssertFalse(ids(NatalNabhasa.evaluate(positions: points, ascendantSign: 1)).contains("gada_yoga"))
        let context = try NatalYogaContext(chart: Chart(julianDay: 2451545,
            ascendantLongitude: 5, positions: points))
        XCTAssertEqual(NatalNabhasa.evaluate(context), NatalNabhasa.evaluate(positions: points, ascendantSign: 0))
    }
}
