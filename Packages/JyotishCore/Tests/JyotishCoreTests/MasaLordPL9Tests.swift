import Foundation
import XCTest
@testable import JyotishCore

/// Selection-policy and Hudda boundary checks independent of any person's
/// horoscope. UploadedPL9ReportsTests separately checks all twelve PDF lords.
final class MasaLordPL9Tests: XCTestCase {
    private func candidate(_ planet: String, strength: Double, aspects: Bool = true,
                           role: String = "Office") -> VarsheshwaraCandidate {
        let bala = PanchaVargiyaBala(kshetra: strength * 4, uchcha: 0, hadda: 0, drekkana: 0, navamsa: 0)
        return VarsheshwaraCandidate(role: role, planet: planet, strengthScore: strength,
                                     aspectsAscendant: aspects, bala: bala)
    }

    private func chart(_ overrides: [String: Double] = [:], ascendant: Double = 0) -> Chart {
        let positions = Dictionary(uniqueKeysWithValues: PlanetaryStrength.planets.map { name in
            (name, PlanetPosition(name: name, longitude: overrides[name] ?? 340, speed: 1))
        })
        return Chart(julianDay: 2451545, ascendantLongitude: ascendant, positions: positions)
    }

    func testPL9MoonIsExcludedWithoutHidingItsAspectOrStrength() throws {
        let moon = candidate("Mjesec", strength: 7)
        let mars = candidate("Mars", strength: 6)
        let muntha = candidate("Venera", strength: 4, aspects: false, role: "Muntha Pati")
        let winner = try Varsheshwara.selectParasharaLight(candidates: [moon, muntha, mars])
        XCTAssertTrue(moon.aspectsAscendant)
        XCTAssertGreaterThan(moon.bala.total, mars.bala.total)
        XCTAssertEqual(winner.planet, "Mars")
        // The PL9 Moon-only branch retains the Muntha lord. Do not substitute
        // a speculative planet in Ithasala with the Moon.
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [moon, muntha]), muntha)
    }

    func testPL9MinimumFiveIsInclusiveAndOtherwiseFallsBackToMuntha() throws {
        let muntha = candidate("Venera", strength: 4, aspects: false, role: "Muntha Pati")
        let below = candidate("Mars", strength: 4.999999)
        let boundary = candidate("Mars", strength: 5)
        let noAspect = candidate("Mars", strength: 7, aspects: false)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [below, muntha]), muntha)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [boundary, muntha]), boundary)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [noAspect, muntha]), muntha)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [muntha]), muntha)
        XCTAssertThrowsError(try Varsheshwara.selectParasharaLight(candidates: [boundary]))
    }

    func testPL9TieUsesCanonicalPlanetOrderAndRetainsUnroundedStrength() throws {
        let muntha = candidate("Venera", strength: 4, aspects: false, role: "Muntha Pati")
        let sun = candidate("Sunce", strength: 6)
        let saturn = candidate("Saturn", strength: 6)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [saturn, muntha, sun]), sun)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [sun, muntha, saturn]), sun)
        // These display as the same hundredth, but PL9 elects the exact larger
        // Panchavargiya total. SB printed-page ranking is a separate policy.
        let stronger = candidate("Saturn", strength: 6.000001)
        XCTAssertEqual(try Varsheshwara.selectParasharaLight(candidates: [sun, muntha, stronger]), stronger)
    }

    func testPL9MonthlyFiveOfficesDoNotAddTheSeparateYearLord() throws {
        let source = chart()
        let withoutYearLord = try MasaLord.calculate(
            natalAscendantSign: 2, annualLord: nil, munthaSign: 1, chart: source,
            isDaytime: false, convention: .parasharaLight, panchavargiyaConvention: .tajika
        )
        let withYearLord = try MasaLord.calculate(
            natalAscendantSign: 2, annualLord: "Saturn", munthaSign: 1, chart: source,
            isDaytime: false, convention: .parasharaLight, panchavargiyaConvention: .tajika
        )
        XCTAssertEqual(withoutYearLord, withYearLord)
        XCTAssertEqual(withYearLord.candidates.count, 5)
        XCTAssertFalse(withYearLord.candidates.contains { $0.role == "Varshesha" })
        let legacy = try MasaLord.calculate(natalAscendantSign: 2, annualLord: "Saturn",
                                             munthaSign: 1, chart: source, isDaytime: false)
        XCTAssertEqual(legacy.candidates.count, 6)
        XCTAssertTrue(legacy.candidates.contains { $0.role == "Varshesha" && $0.planet == "Saturn" })
    }

    func testPL9ElectionDayIsStrictlyMoreThanHalfACircleAheadOfLagna() throws {
        for (sun, expected) in [(0.0, false), (0.000001, false), (179.999999, false),
                                 (180.0, false), (180.000001, true), (359.999999, true)] {
            XCTAssertEqual(try Varsheshwara.parasharaLightDaytime(chart: chart(["Sunce": sun])), expected)
        }
        // Derive the office's luminary from that definition, even when the
        // legacy caller supplies the opposite sunrise-based day flag.
        let source = chart(["Sunce": 181, "Mjesec": 340])
        let result = try MasaLord.calculate(natalAscendantSign: 2, annualLord: nil,
                                            munthaSign: 1, chart: source, isDaytime: false,
                                            convention: .parasharaLight)
        XCTAssertEqual(result.candidates.first { $0.role == "Dina-Ratri Pati" }?.planet, "Venera")
        XCTAssertEqual(result.candidates.first { $0.role == "Tri-Rashi Pati" }?.planet, "Sunce")
        let wrapped = chart(["Sunce": 11], ascendant: 190)
        XCTAssertTrue(try Varsheshwara.parasharaLightDaytime(chart: wrapped))
    }

    func testPL9ChangedHuddaRowsAndInclusiveEndpoints() {
        // Independent table facts from ganaka 08589fa0, describing PL9's
        // actual Hudda. The changes affect Gemini, Sagittarius and Aquarius.
        let cases: [(Int, Double, String)] = [
            (2, 6, "Merkur"), (2, 6.000001, "Venera"), (2, 12, "Venera"),
            (2, 12.000001, "Jupiter"), (2, 17, "Jupiter"), (2, 17.000001, "Mars"),
            (8, 21, "Merkur"), (8, 21.000001, "Mars"), (8, 26, "Mars"), (8, 26.000001, "Saturn"),
            (10, 0, "Venera"), (10, 7, "Venera"), (10, 7.000001, "Merkur"),
            (10, 13, "Merkur"), (10, 13.000001, "Jupiter"),
            (0, 6, "Jupiter"), (0, 6.000001, "Venera"), (11, 28, "Mars"), (11, 28.000001, "Saturn")
        ]
        for (sign, degree, expected) in cases {
            XCTAssertEqual(PlanetaryStrength.huddaLord(sign: sign, degree: degree), expected,
                           "Sign \(sign), degree \(degree)")
        }
    }

    func testPL9HuddaOwnLordScoresAndHistoricalPythonTableRemainSeparate() throws {
        for (planet, longitude) in [("Venera", 305.0), ("Venera", 68.0), ("Mars", 263.0), ("Saturn", 267.0)] {
            let source = chart([planet: longitude])
            XCTAssertEqual(try PlanetaryStrength.panchavargiya(planet: planet, positions: source.positions).hadda, 15)
        }
        // The imported Python Aquarius bound remains Mercury's. With natural
        // Venus/Mercury friendship its old score is 11.25, rather than PL9's15.
        XCTAssertEqual(try Varsheshwara.bala(planet: "Venera", longitude: 305).hadda, 11.25)
    }
}
