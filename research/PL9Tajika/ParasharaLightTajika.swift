// RESEARCH ONLY: excluded from both the app and JyotishCore targets.
import Foundation
@testable import JyotishCore

/// Independent PL9 report model. Algorithm facts are described by the
/// unaffiliated rhuan28/ganaka comparison, pinned to commit
/// 08589fa0c0b2b75bb4c99303016f1c651f610035, docs/spec/time/varshaphala.md.
/// Its reconstructed predicates have documented gaps, especially Kutta and
/// Tambira. The user's supplied transfer observations take precedence over
/// that publication's blanket suppression of Nakata and Yamaya.
public enum ParasharaLightTajika {
    public static let order = [
        "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Nakta", "Yamaya",
        "Manau", "Kambula", "Gairi-Kambula", "Khallasara", "Radda",
        "Duparikutha", "Duttota", "Tambira", "Kutta", "Durupha"
    ]

    /// PL9 uses fixed planetary ranks and degree-in-sign gaps rather than
    /// physical relative velocity. Complete Ithasala includes the one-degree
    /// interval and is also marked exact, independently of direction of motion.
    public static func analyze(_ a: PlanetPosition, _ b: PlanetPosition) throws -> TajikaRelation {
        try validate(a); try validate(b)
        guard a.name != b.name else { throw TajikaError.invalidPlanet(a.name) }
        let first = faster(a, than: b) ? a : b
        let second = faster(a, than: b) ? b : a
        let flags = pairFlags(first, second)
        let ordinary = Tajika.aspect(signA: first.signIndex, signB: second.signIndex)
        let aspect = ordinary ?? (flags.crossing ? "prijelaz znaka" : nil)
        let difference = flags.crossing ? 30 + second.degree - first.degree : abs(second.degree - first.degree)
        return TajikaRelation(
            planetA: a.name, planetB: b.name, faster: first.name, slower: second.name,
            aspect: aspect, orbDifference: difference, combinedOrb: meanOrb(first, second),
            withinOrb: flags.applying || flags.separating || hasOrdinaryContact(first, second),
            isApplying: flags.applying, isExact: flags.complete,
            isSeparating: flags.separating, relativeSpeed: b.speed - a.speed
        )
    }

    /// Returns all sixteen groups, including groups with no formations.
    public static func evaluate(positions: [String: PlanetPosition], ascendantSign: Int) throws -> [TajikaYogaGroup] {
        guard (0..<12).contains(ascendantSign) else { throw TajikaError.invalidSign }
        for name in Tajika.planets {
            guard let position = positions[name] else { throw TajikaError.missingPlanet(name) }
            try validate(position)
            guard position.name == name else { throw TajikaError.invalidPlanet(position.name) }
        }
        let context = try Context(positions: positions, ascendantSign: ascendantSign)
        var formations: [String: [TajikaYogaFormation]] = [:]

        func add(_ name: String, pair: [String], helpers: [String] = []) {
            let orderedPair = Tajika.planets.filter { pair.contains($0) }
            let orderedHelpers = Tajika.planets.filter { helpers.contains($0) && !orderedPair.contains($0) }
            let participants = orderedPair.isEmpty ? Tajika.planets : orderedPair + orderedHelpers
            let value = TajikaYogaFormation(pair: orderedPair, helpers: orderedHelpers, participants: participants)
            if !(formations[name] ?? []).contains(where: { $0.id == value.id }) {
                formations[name, default: []].append(value)
            }
        }

        if context.houses.values.allSatisfy({ !Context.cadent.contains($0) }) { add("Ishkavala", pair: []) }
        if context.houses.values.allSatisfy({ Context.cadent.contains($0) }) { add("Induvara", pair: []) }

        for first in Tajika.planets {
            for second in Tajika.planets where first != second {
                let a = positions[first]!, b = positions[second]!
                let pair = [first, second]
                let flags = pairFlags(a, b)
                let applying = ordinaryApplying(a, b)
                if flags.applying { add("Ithasala", pair: pair) }
                // This leading-planet omission belongs to the reconstructed
                // report model, not to the underlying Ithasala predicate.
                guard first != "Jupiter" else { continue }
                if flags.separating { add("Isarapha", pair: pair) }

                if applying {
                    let maleficHelpers = ["Mars", "Saturn"].filter { context.aspect($0, first) }
                    // The reconstruction includes conjunction here. Its
                    // self-aspect edge remains explicit in this isolated model.
                    if !maleficHelpers.isEmpty { add("Manau", pair: pair, helpers: maleficHelpers) }
                    if first != "Mjesec", second != "Mjesec",
                       ordinaryApplying(positions["Mjesec"]!, a) || ordinaryApplying(positions["Mjesec"]!, b) {
                        add("Kambula", pair: pair, helpers: ["Mjesec"])
                    }
                    if first != "Mjesec", second != "Mjesec", context.unqualifiedMoon {
                        let moon = positions["Mjesec"]!
                        let nextSign = (moon.signIndex + 1) % 12
                        let helpers = Tajika.planets.filter { helper in
                            guard ![first, second, "Mjesec"].contains(helper), context.strength(helper) >= 15 else { return false }
                            let point = positions[helper]!
                            return signAspect(nextSign, point.signIndex) && acrossGap(moon, point) < meanOrb(moon, point)
                        }
                        if moon.degree > 29, signAspect(nextSign, a.signIndex), signAspect(nextSign, b.signIndex),
                           acrossGap(moon, a) < meanOrb(moon, a), acrossGap(moon, b) < meanOrb(moon, b), !helpers.isEmpty {
                            add("Gairi-Kambula", pair: pair, helpers: ["Mjesec"] + helpers)
                        }
                        if !ordinaryApplying(moon, a), !ordinaryApplying(moon, b),
                           moon.signIndex != a.signIndex, moon.signIndex != b.signIndex {
                            add("Khallasara", pair: pair, helpers: ["Mjesec"])
                        }
                    }
                    let afflicted = pair.contains { planet in
                        context.combust[planet]! || context.debilitated(planet)
                            || Context.dusthana.contains(context.houses[planet]!)
                            || ["Mars", "Saturn"].contains { context.aspect($0, planet) }
                    }
                    if afflicted { add("Radda", pair: pair) }
                    if (context.strongDignity(second) || context.strength(second) >= 15),
                       !context.strongDignity(first), context.strength(first) < 5, !context.combust[first]! {
                        add("Duparikutha", pair: pair)
                    }
                }

                // Source rule19 does not test an Ithasala link to its strong
                // helper; that differs from the prose on the user's PDF.
                if context.strength(first) < 5, context.strength(second) < 5 {
                    let helpers = Tajika.planets.filter {
                        !pair.contains($0) && context.strength($0) >= 15 && context.strongDignity($0)
                    }
                    if !helpers.isEmpty { add("Duttota", pair: pair, helpers: helpers) }
                }
                if pair.allSatisfy({ Context.dusthana.contains(context.houses[$0]!)
                    && positions[$0]!.isRetrograde && context.combust[$0]! }) {
                    add("Durupha", pair: pair)
                }
            }
        }

        let lagnesha = Astro.signLords[ascendantSign]
        let lagnaLord = positions[lagnesha]!
        for other in Tajika.planets where other != lagnesha {
            if other == "Jupiter", [8, 9].contains(ascendantSign) { continue }
            if other == "Venera", [1, 7].contains(ascendantSign) { continue }
            let point = positions[other]!
            let pair = [lagnesha, other]
            // The reconstructed Tambira terminal degree belongs to the first
            // argument, which this report scan supplies as the Lagna lord.
            if !signAspect(lagnaLord.signIndex, point.signIndex), lagnaLord.degree > 29,
               signAspect((lagnaLord.signIndex + 1) % 12, point.signIndex),
               faster(lagnaLord, than: point), !lagnaLord.isRetrograde,
               acrossGap(lagnaLord, point) < meanOrb(lagnaLord, point) {
                add("Tambira", pair: pair)
            }
            if pair.allSatisfy({ !Context.cadent.contains(context.houses[$0]!) }) {
                let rest = Tajika.planets.filter { !pair.contains($0) }
                let friendly = rest.contains { helper in pair.contains { context.relation(helper, $0) == 1 } }
                let hostile = rest.contains { helper in pair.contains { context.relation(helper, $0) == -1 } }
                if friendly && !hostile { add("Kutta", pair: pair) }
            }
        }
        for (name, values) in transferFormations(positions: positions) { formations[name] = values }
        return order.map { TajikaYogaGroup(name: $0, formations: formations[$0] ?? []) }
    }

    private static func validate(_ position: PlanetPosition) throws {
        guard Tajika.planets.contains(position.name) else { throw TajikaError.invalidPlanet(position.name) }
        guard position.longitude.isFinite, position.speed.isFinite, (0..<360).contains(position.longitude) else {
            throw TajikaError.invalidCoordinate
        }
    }

    static func faster(_ first: PlanetPosition, than second: PlanetPosition) -> Bool {
        Tajika.planets.firstIndex(of: first.name)! < Tajika.planets.firstIndex(of: second.name)!
    }
    static func signAspect(_ first: Int, _ second: Int) -> Bool { Tajika.aspect(signA: first, signB: second) != nil }
    static func meanOrb(_ first: PlanetPosition, _ second: PlanetPosition) -> Double {
        (Tajika.deeptamsha[first.name]! + Tajika.deeptamsha[second.name]!) / 2
    }
    private static func acrossGap(_ first: PlanetPosition, _ second: PlanetPosition) -> Double { 30 + second.degree - first.degree }

    static func hasOrdinaryContact(_ first: PlanetPosition, _ second: PlanetPosition) -> Bool {
        signAspect(first.signIndex, second.signIndex) && abs(first.degree - second.degree) < meanOrb(first, second)
    }
    static func ordinaryApplying(_ first: PlanetPosition, _ second: PlanetPosition) -> Bool {
        faster(first, than: second) && !first.isRetrograde && first.degree < second.degree && hasOrdinaryContact(first, second)
    }
    static func ordinarySeparating(_ first: PlanetPosition, _ second: PlanetPosition) -> Bool {
        let gap = first.degree - second.degree
        return faster(first, than: second) && gap > 1 && gap < 30 && hasOrdinaryContact(first, second)
    }
    private static func pairFlags(_ first: PlanetPosition, _ second: PlanetPosition) -> (applying: Bool, separating: Bool, complete: Bool, crossing: Bool) {
        guard faster(first, than: second) else { return (false, false, false, false) }
        let complete = signAspect(first.signIndex, second.signIndex) && abs(first.degree - second.degree) < 1
        let possibleCrossing = !first.isRetrograde && acrossGap(first, second) < meanOrb(first, second)
        let terminal = first.degree > 29 && signAspect((first.signIndex + 1) % 12, second.signIndex) && possibleCrossing
        let conjunction = second.signIndex == (first.signIndex + 1) % 12 && possibleCrossing
        return (ordinaryApplying(first, second) || complete || terminal || conjunction,
                ordinarySeparating(first, second), complete, terminal || conjunction)
    }

    private struct Context {
        static let cadent: Set<Int> = [3, 6, 9, 12]
        static let dusthana: Set<Int> = [6, 8, 12]
        let positions: [String: PlanetPosition]
        let houses: [String: Int]
        let pancha: [String: PanchaVargiyaBala]
        let combust: [String: Bool]

        init(positions: [String: PlanetPosition], ascendantSign: Int) throws {
            self.positions = positions
            houses = Dictionary(uniqueKeysWithValues: Tajika.planets.map {
                ($0, Astro.house(sign: positions[$0]!.signIndex, ascendantSign: ascendantSign))
            })
            pancha = try Dictionary(uniqueKeysWithValues: Tajika.planets.map {
                ($0, try PlanetaryStrength.panchavargiya(planet: $0, positions: positions))
            })
            let sun = positions["Sunce"]!.longitude
            combust = Dictionary(uniqueKeysWithValues: Tajika.planets.map { planet in
                let point = positions[planet]!
                let orb: Double
                switch planet {
                case "Mars": orb = 17
                case "Merkur": orb = point.isRetrograde ? 12 : 14
                case "Jupiter": orb = 11
                case "Venera": orb = point.isRetrograde ? 8 : 10
                case "Saturn": orb = 15
                default: return (planet, false)
                }
                return (planet, abs(Astro.signedDifference(point.longitude - sun)) < orb)
            })
        }

        func aspect(_ first: String, _ second: String) -> Bool {
            signAspect(positions[first]!.signIndex, positions[second]!.signIndex)
        }
        func relation(_ first: String, _ second: String) -> Int {
            let distance = (positions[first]!.signIndex - positions[second]!.signIndex + 12) % 12
            if [2, 4, 8, 10].contains(distance) { return 1 }
            return [0, 3, 6, 9].contains(distance) ? -1 : 0
        }
        func strength(_ planet: String) -> Double { pancha[planet]!.total }
        func debilitated(_ planet: String) -> Bool {
            positions[planet]!.signIndex == (PlanetDignity.exaltation[planet]!.0 + 6) % 12
        }
        func strongDignity(_ planet: String) -> Bool {
            let point = positions[planet]!
            if Astro.signLords[point.signIndex] == planet { return true }
            let sign = PlanetDignity.exaltation[planet]!.0
            let upper: Double = planet == "Merkur" ? 15 : 30
            return point.signIndex == sign && point.degree > 0 && point.degree < upper
        }
        var unqualifiedMoon: Bool {
            let moon = positions["Mjesec"]!
            if moon.signIndex == 1 && moon.degree > 0 { return false }
            if debilitated("Mjesec") { return false }
            let value = pancha["Mjesec"]!
            // This source threshold29 exceeds the Hudda component maximum15;
            // retain the documented peculiarity instead of fitting a value.
            if value.hadda >= 29 || value.drekkana >= 9 || value.navamsa >= 5 { return false }
            return Tajika.planets.filter { $0 != "Mjesec" }.allSatisfy { !aspect($0, "Mjesec") }
        }
    }
}
