import Foundation
import XCTest
@testable import JyotishCore

final class JaiminiTests: XCTestCase {
    // Anonymous D1. Sign starts and unrounded degrees are direct inputs.
    private let fixture: [(String, Double)] = [
        ("Saturn", 90 + 22.59345), ("Venera", 270 + 26.16978), ("Rahu", 180 + 6.64076),
        ("Mjesec", 300 + 20.07244), ("Merkur", 240 + 29.51259), ("Mars", 240 + 2.30833),
        ("Ketu", 6.64076), ("Sunce", 240 + 11.27411), ("Jupiter", 28.31826)
    ]

    private func snapshot(_ changes: [String: Double] = [:], excluding: String? = nil,
                          reverse: Bool = false, ascendant: Double = 345, fraction: Double? = nil) -> Jaimini {
        var positions: [String: PlanetPosition] = [:]
        for (name, value) in reverse ? Array(fixture.reversed()) : fixture where name != excluding {
            let retrograde = ["Jupiter", "Saturn", "Rahu", "Ketu"].contains(name)
            positions[name] = PlanetPosition(name: name, longitude: changes[name] ?? value, speed: retrograde ? -1 : 1)
        }
        let chart = Chart(julianDay: 2451545, ascendantLongitude: ascendant, positions: positions)
        return Jaimini(chart: chart, lunarFraction: fraction)
    }

    func testSevenKarakaRolesHousesAndNavamsha() throws {
        let d1 = snapshot()
        let rows = d1.karakas
        XCTAssertEqual(rows.map(\.rank), Array(1...7))
        XCTAssertEqual(rows.map(\.id), ["Merkur", "Jupiter", "Venera", "Saturn", "Mjesec", "Sunce", "Mars"])
        XCTAssertEqual(rows.compactMap(\.role), [.AK, .AmK, .BK, .MK, .PK, .GK, .DK])
        XCTAssertEqual(rows.compactMap { $0.role?.name }, [
            "Atmakaraka", "Amatyakaraka", "Bhratrukaraka", "Matrukaraka",
            "Putrakaraka", "Gnatikaraka", "Darakaraka"
        ])
        XCTAssertEqual(rows.map(\.planet.sign), [8, 0, 9, 3, 10, 8, 8])
        XCTAssertEqual(rows.compactMap(\.planet.house), [10, 2, 11, 5, 12, 10, 10])
        XCTAssertEqual(rows.map(\.planet.navamsha), [8, 8, 4, 9, 0, 3, 0])
        XCTAssertEqual(rows.filter(\.planet.position.isRetrograde).map(\.id), ["Jupiter", "Saturn"])
        XCTAssertEqual(rows.first?.planet.dispositor, "Jupiter")
        XCTAssertEqual(rows.last?.planet.dispositor, "Jupiter")
        XCTAssertEqual(rows, snapshot(reverse: true).karakas)
        for row in rows {
            XCTAssertEqual(d1.originSign(.karaka(try XCTUnwrap(row.role))), row.planet.sign)
        }
        // Neither the ascendant nor an additional body can take AK.
        let extra = PlanetPosition(name: "Uran", longitude: 29.99, speed: 0)
        var positions = Dictionary(uniqueKeysWithValues: d1.planets.map { ($0.id, $0.position) })
        positions[extra.name] = extra
        let extended = Chart(julianDay: 2451545, ascendantLongitude: 359.999, positions: positions)
        XCTAssertEqual(Jaimini(chart: extended, lunarFraction: nil).karakas, rows)
    }

    func testRashiDrishtiAcrossAllSigns() {
        let expected = [
            [4,7,10], [3,6,9], [5,8,11], [1,7,10], [0,6,9], [2,8,11],
            [1,4,10], [0,3,9], [2,5,11], [1,4,7], [0,3,6], [2,5,8]
        ]
        for (sign, targets) in expected.enumerated() {
            XCTAssertEqual(Jaimini.aspectSigns(from: sign), targets)
            for target in targets { XCTAssertTrue(Jaimini.aspectSigns(from: target).contains(sign)) }
        }
        let d1 = snapshot()
        let aspected = Jaimini.aspectSigns(from: 11)
        XCTAssertEqual(aspected.map { Astro.signs[$0] }, ["Blizanci", "Djevica", "Strijelac"])
        XCTAssertEqual(aspected.map { d1.occupants(of: $0).map(\.id) }, [[], [], ["Sunce", "Mars", "Merkur"]])
    }

    func testSeventhHouseFourUnopposedPairs() throws {
        let d1 = snapshot()
        XCTAssertEqual(d1.originSign(.house(7)), 5)
        let pairs = try XCTUnwrap(d1.argala(from: .house(7))).pairs
        XCTAssertEqual(pairs.map(\.argala.position), [2, 4, 11, 5])
        XCTAssertEqual(pairs.map(\.opposite.position), [12, 10, 3, 9])
        XCTAssertEqual(pairs.map(\.supplementary), [false, false, false, true])
        XCTAssertEqual(pairs.map(\.argala.sign), [6, 8, 3, 9])
        XCTAssertEqual(pairs.map(\.opposite.sign), [4, 2, 7, 1])
        XCTAssertEqual(pairs.map { $0.argala.planets.map(\.id) },
                       [["Rahu"], ["Sunce", "Mars", "Merkur"], ["Saturn"], ["Venera"]])
        XCTAssertEqual(pairs.map(\.opposite.planets.count), [0, 0, 0, 0])
        XCTAssertEqual(pairs.map(\.outcome), [.clear, .clear, .clear, .clear])
    }

    func testDarakarakaAndAtmakarakaShareSagittarius() throws {
        let d1 = snapshot()
        XCTAssertEqual(d1.originSign(.karaka(.DK)), 8)
        let result = try XCTUnwrap(d1.argala(from: .karaka(.DK)))
        XCTAssertEqual(d1.argala(from: .planet("Mars")), result)
        XCTAssertEqual(d1.argala(from: .karaka(.AK)), result)
        XCTAssertNotEqual(d1.argala(from: .house(7)), result)
        let pairs = result.pairs
        XCTAssertEqual(pairs.map(\.argala.sign), [9, 11, 6, 0])
        XCTAssertEqual(pairs.map(\.opposite.sign), [7, 5, 10, 4])
        XCTAssertEqual(pairs.map { $0.argala.planets.map(\.id) }, [["Venera"], [], ["Rahu"], ["Jupiter", "Ketu"]])
        XCTAssertEqual(pairs.map { $0.opposite.planets.map(\.id) }, [[], [], ["Mjesec"], []])
        XCTAssertEqual(pairs.map(\.outcome), [.clear, .empty, .clear, .clear])
        let pair = try XCTUnwrap(pairs.first { $0.id == 11 })
        XCTAssertEqual(pair.argala.planets.first?.quarter, 1)
        XCTAssertEqual(pair.opposite.planets.first?.quarter, 3)
        XCTAssertEqual(pair.qualifyingCount, 0)
    }

    func testOnlyNodeOriginsReverseCounting() throws {
        let d1 = snapshot()
        func secondAndTwelfth(_ origin: Jaimini.Origin) throws -> [Int] {
            let pair = try XCTUnwrap(d1.argala(from: origin)?.pairs.first)
            return [pair.argala.sign, pair.opposite.sign]
        }
        XCTAssertEqual(try secondAndTwelfth(.planet("Rahu")), [5, 7])
        XCTAssertEqual(try secondAndTwelfth(.house(8)), [7, 5])
        XCTAssertEqual(try secondAndTwelfth(.planet("Ketu")), [11, 1])
        XCTAssertEqual(try secondAndTwelfth(.house(2)), [1, 11])
        // Retrograde Jupiter shares Aries with Ketu.
        XCTAssertEqual(try secondAndTwelfth(.planet("Jupiter")), [1, 11])
        XCTAssertEqual(try secondAndTwelfth(.karaka(.AmK)), [1, 11])
        XCTAssertNil(d1.argala(from: .house(0)))
        XCTAssertNil(d1.argala(from: .house(13)))
        XCTAssertNil(d1.argala(from: .planet("Uran")))
        for start in 0..<12 {
            var forward = start, backward = start
            for place in 1...12 {
                XCTAssertEqual(Jaimini.sign(from: start, position: place, reversed: false), forward)
                XCTAssertEqual(Jaimini.sign(from: start, position: place, reversed: true), backward)
                forward = forward == 11 ? 0 : forward + 1
                backward = backward == 0 ? 11 : backward - 1
            }
        }
    }

    func testEverySignQuarterAndNavamshaBoundary() throws {
        func point(_ angle: Double) throws -> Jaimini.Planet {
            try XCTUnwrap(snapshot(["Mars": angle]).planets.first { $0.id == "Mars" })
        }
        XCTAssertEqual(try point(360), try point(0))
        XCTAssertEqual(try point(-30), try point(330))
        XCTAssertEqual(try point(750).degree, 0)
        for n in 1...48 {
            let boundary = Double(n) * 7.5
            let previous = try point(boundary.nextDown)
            XCTAssertEqual(previous.sign, (n - 1) / 4)
            XCTAssertEqual(previous.quarter, (n - 1) % 4 + 1)
            for angle in [boundary, boundary.nextUp] {
                let current = try point(angle)
                XCTAssertEqual(current.sign, n / 4 % 12)
                XCTAssertEqual(current.quarter, n % 4 + 1)
            }
            if n % 4 == 0 { XCTAssertEqual(try point(boundary).degree, 0) }
        }
        for n in 1...108 {
            let boundary = Double(10 * n) / 3
            XCTAssertEqual(try point(boundary.nextDown).navamsha, (n - 1) % 12)
            XCTAssertEqual(try point(boundary).navamsha, n % 12)
            XCTAssertEqual(try point(boundary.nextUp).navamsha, n % 12)
        }
    }

    func testFullPrecisionTieAndMissingData() throws {
        let near = snapshot(["Merkur": 29.0, "Jupiter": 29.0.nextUp])
        XCTAssertEqual(near.karakas.prefix(2).map(\.id), ["Jupiter", "Merkur"])
        XCTAssertEqual(near.karakas.prefix(2).compactMap(\.role), [.AK, .AmK])
        let equal = ["Merkur": 269.0, "Jupiter": 29.0]
        for order in [false, true] {
            let tied = snapshot(equal, reverse: order)
            let first = tied.karakas.filter { $0.rank == 1 }
            XCTAssertEqual(Set(first.map(\.id)), ["Jupiter", "Merkur"])
            XCTAssertEqual(first.map(\.roles), [[.AK, .AmK], [.AK, .AmK]])
            XCTAssertTrue(first.allSatisfy { $0.role == nil })
            XCTAssertNil(tied.originSign(.karaka(.AK)))
            XCTAssertNil(tied.originSign(.karaka(.AmK)))
            XCTAssertEqual(tied.karakas.first { $0.rank == 3 }?.role, .BK)
            XCTAssertNotNil(tied.argala(from: .planet("Merkur")))
        }
        for missing in [snapshot(excluding: "Merkur"), snapshot(["Merkur": .nan]), snapshot(["Merkur": .infinity])] {
            XCTAssertEqual(missing.missing, ["Merkur"])
            XCTAssertTrue(missing.karakas.isEmpty)
            XCTAssertNil(missing.argala(from: .house(1)))
        }
        let noNode = snapshot(excluding: "Ketu")
        XCTAssertEqual(noNode.karakas, snapshot().karakas)
        XCTAssertNil(noNode.argala(from: .house(7)))
        let noLagna = snapshot(ascendant: .nan)
        XCTAssertNil(noLagna.argala(from: .house(1)))
        XCTAssertNotNil(noLagna.argala(from: .planet("Mars")))
    }

    // Place named planets in quarters of the second and twelfth signs from Aries.
    private func pair(_ left: [Int], _ right: [Int], stronger: Bool = false) -> Jaimini.Pair {
        let names = ["Sunce", "Mars", "Jupiter", "Saturn", "Venera", "Merkur"]
        var positions: [String: Double] = [:]
        for (index, quarter) in left.enumerated() {
            positions[names[index]] = 30 + Double(quarter - 1) * 7.5
        }
        for (index, quarter) in right.enumerated() {
            positions[names[left.count + index]] = 330 + Double(quarter - 1) * 7.5
        }
        let d1 = snapshot(positions, ascendant: 0)
        return Jaimini.Pair(argala: .init(position: 2, sign: 1, planets: d1.occupants(of: 1)),
                            opposite: .init(position: 12, sign: 11, planets: d1.occupants(of: 11)),
                            strongerArgala: stronger)
    }

    func testSixteenDirectedQuarterCombinations() {
        let expected: [[Jaimini.Outcome]] = [
            [.clear, .clear, .clear, .obstructed],
            [.clear, .clear, .obstructed, .clear],
            [.clear, .clear, .clear, .clear],
            [.clear, .clear, .clear, .clear]
        ]
        for q in 1...4 {
            for other in 1...4 {
                let p = pair([q], [other])
                let status = expected[q - 1][other - 1]
                XCTAssertEqual(p.outcome, status, "\(q) → \(other)")
                XCTAssertEqual(p.members.first?.matches.map(\.id), status == .obstructed ? ["Mars"] : [])
            }
        }
        XCTAssertEqual(pair([], []).outcome, .empty)
        XCTAssertEqual(pair([], [4]).outcome, .empty)
        XCTAssertEqual(pair([1], []).outcome, .clear)
    }

    func testNumberAndStrengthAndAmbiguousObstructions() {
        let partial = pair([1, 2], [4, 2])
        XCTAssertEqual(partial.outcome, .partial)
        XCTAssertEqual(partial.members.map(\.outcome), [.obstructed, .clear])
        XCTAssertEqual(partial.members.map { $0.matches.map(\.id) }, [["Jupiter"], []])
        let two = pair([1, 2], [4, 3])
        XCTAssertEqual(two.outcome, .obstructed)
        XCTAssertEqual(two.qualifyingCount, 2)
        XCTAssertEqual(two.members.map { $0.matches.map(\.id) }, [["Jupiter"], ["Saturn"]])
        let shared = pair([1, 1], [4, 2])
        XCTAssertEqual(shared.qualifyingCount, 1)
        XCTAssertEqual(shared.outcome, .uncertain)
        XCTAssertEqual(shared.members.map(\.outcome), [.uncertain, .uncertain])
        let many = pair([1, 2, 4], [4, 3, 3])
        XCTAssertEqual(many.outcome, .uncertain)
        XCTAssertEqual(many.members.map(\.outcome), [.obstructed, .uncertain, .clear])
        let more = pair([1, 1], [4])
        XCTAssertEqual(more.outcome, .prevails)
        XCTAssertEqual(more.qualifyingCount, 1)
        // Conditional evidence only. No planetary score enters this branch.
        XCTAssertEqual(pair([1], [4], stronger: true).outcome, .prevails)
        XCTAssertEqual(pair([1], [2], stronger: true).outcome, .clear)
    }

    func testViparitaThirdIsIndependentOfRegularPair() throws {
        // Scorpio is the third from the seventh house in the test D1.
        let two = try XCTUnwrap(snapshot(["Sunce": 211, "Mars": 213]).argala(from: .house(7)))
        XCTAssertEqual(two.maleficsInThird.map(\.id), ["Sunce", "Mars"])
        XCTAssertFalse(two.viparita)
        let three = try XCTUnwrap(snapshot(["Sunce": 211, "Mars": 213, "Saturn": 214]).argala(from: .house(7)))
        XCTAssertEqual(three.maleficsInThird.map(\.id), ["Sunce", "Mars", "Saturn"])
        XCTAssertTrue(three.viparita)
        XCTAssertEqual(three.pairs.count, 4)
        let regular = try XCTUnwrap(three.pairs.first { $0.id == 11 })
        XCTAssertEqual(regular.opposite.planets.count, 3)
        XCTAssertEqual(regular.outcome, .empty)
    }

    func testMaleficsNodesWaningMoonAndMercuryAssociation() throws {
        func malefics(_ changes: [String: Double]) throws -> [String] {
            try XCTUnwrap(snapshot(changes).argala(from: .house(7))).maleficsInThird.map(\.id)
        }
        XCTAssertEqual(try malefics(["Rahu": 211, "Ketu": 31]), ["Rahu"])
        XCTAssertEqual(try malefics(["Ketu": 211, "Rahu": 31]), ["Ketu"])
        XCTAssertEqual(try malefics(["Sunce": 31, "Mjesec": 211.0.nextDown]), [])
        XCTAssertEqual(try malefics(["Sunce": 31, "Mjesec": 211]), ["Mjesec"])
        XCTAssertEqual(try malefics(["Sunce": 31, "Mjesec": 212]), ["Mjesec"])
        XCTAssertEqual(try malefics(["Merkur": 213, "Venera": 214, "Jupiter": 215]), [])
        XCTAssertEqual(try malefics(["Merkur": 213, "Saturn": 214]), ["Merkur", "Saturn"])
    }

    func testPeriodBadgesDoNotChangeGeometryOrOutcomes() throws {
        let d1 = snapshot()
        let natal = try XCTUnwrap(d1.argala(from: .house(7)))
        let first = Jaimini.Periods(lords: ["Merkur", "Saturn", "Venera"])
        let second = Jaimini.Periods(lords: ["Rahu", "Rahu", "Rahu", "Merkur"])
        func labels(_ periods: Jaimini.Periods) -> [[Jaimini.Level]] {
            natal.pairs.map { pair in pair.argala.planets.flatMap { periods.levels(for: $0.id) } }
        }
        XCTAssertEqual(labels(first), [[], [.maha], [.antar], [.pratyantar]])
        XCTAssertEqual(labels(second), [[.maha, .antar, .pratyantar], [], [], []])
        XCTAssertEqual(first.levels(for: "Merkur"), [.maha])
        XCTAssertEqual(second.levels(for: "Merkur"), [])
        let mars = try XCTUnwrap(d1.argala(from: .planet("Mars")))
        let moon = try XCTUnwrap(mars.pairs.first { $0.id == 11 }?.opposite.planets.first)
        XCTAssertEqual(Jaimini.Periods(lords: ["Merkur", "Mjesec", "Mjesec"]).levels(for: moon.id),
                       [.antar, .pratyantar])
        let birth = Date(timeIntervalSince1970: 946728000)
        let later = birth.addingTimeInterval(3652 * 86400)
        XCTAssertNil(d1.periods(birthDate: birth, at: later))
        let timed = snapshot(fraction: 0.25)
        XCTAssertNil(timed.periods(birthDate: birth, at: birth.addingTimeInterval(-1)))
        let atBirth = try XCTUnwrap(timed.periods(birthDate: birth, at: birth))
        let after = try XCTUnwrap(timed.periods(birthDate: birth, at: later))
        XCTAssertNotEqual(atBirth, after)
        XCTAssertEqual(timed.karakas, d1.karakas)
        XCTAssertEqual(timed.argala(from: .house(7)), natal)
        XCTAssertEqual(timed.argala(from: .planet("Mars")), mars)
    }
}
