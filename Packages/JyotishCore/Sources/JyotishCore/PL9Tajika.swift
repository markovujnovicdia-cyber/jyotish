import Foundation

/// The eight supported PL9 chart-wide conditions, separate from the preserved
/// Python and angular-aspect conventions. Numerical rule facts are described
/// independently by rhuan28/ganaka, commit
/// 08589fa0c0b2b75bb4c99303016f1c651f610035,
/// docs/spec/time/varshaphala.md. Unknown families are not evaluated.
public enum PL9Tajika {
    public static let supportedNames = [
        "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Manau", "Kambula",
        "Radda", "Duparikutha"
    ]

    /// Fixed planetary ranks, degree-in-sign gaps and half-sum orbs. Complete
    /// Ithasala occupies the strict one-degree interval, regardless of motion.
    /// Jupiter-first omission belongs to the report scan, not this relation.
    public static func analyze(_ a: PlanetPosition, _ b: PlanetPosition) throws -> TajikaRelation {
        try validate(a); try validate(b)
        guard a.name != b.name else { throw TajikaError.invalidPlanet(a.name) }
        let first = faster(a, than: b) ? a : b
        let second = faster(a, than: b) ? b : a
        let flags = pairFlags(first, second)
        let ordinaryAspect = Tajika.aspect(signA: first.signIndex, signB: second.signIndex)
        let aspect = flags.crossing ? "prijelaz znaka" : ordinaryAspect
        let difference = flags.crossing ? acrossGap(first, second) : abs(second.degree - first.degree)
        return TajikaRelation(
            planetA: a.name, planetB: b.name, faster: first.name, slower: second.name,
            aspect: aspect, orbDifference: difference, combinedOrb: meanOrb(first, second),
            withinOrb: flags.applying || flags.separating || ordinaryContact(first, second),
            isApplying: flags.applying, isExact: flags.complete,
            isSeparating: flags.separating, relativeSpeed: b.speed - a.speed
        )
    }

    /// Returns active groups only. The eight unconfirmed families are omitted.
    public static func activeYogas(
        positions: [String: PlanetPosition], ascendantSign: Int
    ) throws -> [TajikaYogaGroup] {
        guard (0..<12).contains(ascendantSign) else { throw TajikaError.invalidSign }
        for name in Tajika.planets {
            guard let position = positions[name] else { throw TajikaError.missingPlanet(name) }
            try validate(position)
            guard position.name == name else { throw TajikaError.invalidPlanet(position.name) }
        }
        let context = try Context(positions: positions, ascendantSign: ascendantSign)
        var groups: [String: [TajikaYogaFormation]] = [:]

        func add(_ name: String, pair: [String], helpers: [String] = []) {
            let orderedPair = Tajika.planets.filter { pair.contains($0) }
            let orderedHelpers = Tajika.planets.filter {
                helpers.contains($0) && !orderedPair.contains($0)
            }
            let participants = orderedPair.isEmpty ? Tajika.planets : orderedPair + orderedHelpers
            let formation = TajikaYogaFormation(pair: orderedPair, helpers: orderedHelpers,
                                                participants: participants)
            if !(groups[name] ?? []).contains(where: { $0.id == formation.id }) {
                groups[name, default: []].append(formation)
            }
        }

        if context.houses.values.allSatisfy({ !Context.cadent.contains($0) }) {
            add("Ishkavala", pair: [])
        }
        if context.houses.values.allSatisfy({ Context.cadent.contains($0) }) {
            add("Induvara", pair: [])
        }
        // Fixed rank order prevents reversed duplicate pairs without using
        // physical relative velocity to choose a faster planet.
        for (index, firstName) in Tajika.planets.enumerated() {
            for secondName in Tajika.planets.dropFirst(index + 1) {
                let first = positions[firstName]!, second = positions[secondName]!
                let pair = [firstName, secondName]
                let flags = pairFlags(first, second)
                if flags.applying { add("Ithasala", pair: pair) }
                // This report-level omission preserves Jupiter/Saturn Ithasala.
                guard firstName != "Jupiter" else { continue }
                if flags.separating { add("Isarapha", pair: pair) }
                // Complete and crossing subtypes above do not automatically
                // enter the ordinary-Ithasala predicates below.
                guard ordinaryApplying(first, second) else { continue }

                let malefics = ["Mars", "Saturn"].filter { context.aspect($0, firstName) }
                if !malefics.isEmpty { add("Manau", pair: pair, helpers: malefics) }
                if firstName != "Mjesec", secondName != "Mjesec",
                   ordinaryApplying(positions["Mjesec"]!, first)
                    || ordinaryApplying(positions["Mjesec"]!, second) {
                    add("Kambula", pair: pair, helpers: ["Mjesec"])
                }
                let afflicted = pair.contains { name in
                    context.combust[name]! || context.debilitated(name)
                        || Context.dusthana.contains(context.houses[name]!)
                        || ["Mars", "Saturn"].contains { context.aspect($0, name) }
                }
                if afflicted { add("Radda", pair: pair) }
                if (context.strongDignity(secondName) || context.strength(secondName) >= 15),
                   !context.strongDignity(firstName), context.strength(firstName) < 5,
                   !context.combust[firstName]! {
                    add("Duparikutha", pair: pair)
                }
            }
        }
        return supportedNames.compactMap { name in
            guard let formations = groups[name], !formations.isEmpty else { return nil }
            return TajikaYogaGroup(name: name, formations: formations)
        }
    }

    private static func validate(_ position: PlanetPosition) throws {
        guard Tajika.planets.contains(position.name) else { throw TajikaError.invalidPlanet(position.name) }
        guard position.longitude.isFinite, position.speed.isFinite,
              (0..<360).contains(position.longitude) else { throw TajikaError.invalidCoordinate }
    }
    private static func faster(_ first: PlanetPosition, than second: PlanetPosition) -> Bool {
        Tajika.planets.firstIndex(of: first.name)! < Tajika.planets.firstIndex(of: second.name)!
    }
    private static func hasSignAspect(_ first: PlanetPosition, _ second: PlanetPosition) -> Bool {
        Tajika.aspect(signA: first.signIndex, signB: second.signIndex) != nil
    }
    private static func meanOrb(_ first: PlanetPosition, _ second: PlanetPosition) -> Double {
        (Tajika.deeptamsha[first.name]! + Tajika.deeptamsha[second.name]!) / 2
    }
    private static func acrossGap(_ first: PlanetPosition, _ second: PlanetPosition) -> Double {
        30 + second.degree - first.degree
    }
    private static func ordinaryContact(_ first: PlanetPosition, _ second: PlanetPosition) -> Bool {
        hasSignAspect(first, second) && abs(first.degree - second.degree) < meanOrb(first, second)
    }
    private static func ordinaryApplying(_ first: PlanetPosition, _ second: PlanetPosition) -> Bool {
        faster(first, than: second) && !first.isRetrograde
            && first.degree < second.degree && ordinaryContact(first, second)
    }
    private static func pairFlags(
        _ first: PlanetPosition, _ second: PlanetPosition
    ) -> (applying: Bool, separating: Bool, complete: Bool, crossing: Bool) {
        let complete = hasSignAspect(first, second) && abs(first.degree - second.degree) < 1
        let canCross = !first.isRetrograde && acrossGap(first, second) < meanOrb(first, second)
        let terminal = first.degree > 29
            && Tajika.aspect(signA: (first.signIndex + 1) % 12, signB: second.signIndex) != nil
            && canCross
        let conjunction = second.signIndex == (first.signIndex + 1) % 12 && canCross
        let gap = first.degree - second.degree
        let separating = gap > 1 && gap < 30 && ordinaryContact(first, second)
        return (ordinaryApplying(first, second) || complete || terminal || conjunction,
                separating, complete, terminal || conjunction)
    }

    private struct Context {
        static let cadent: Set<Int> = [3, 6, 9, 12]
        static let dusthana: Set<Int> = [6, 8, 12]
        let positions: [String: PlanetPosition]
        let houses: [String: Int]
        let strengths: [String: PanchaVargiyaBala]
        let combust: [String: Bool]

        init(positions: [String: PlanetPosition], ascendantSign: Int) throws {
            self.positions = positions
            houses = Dictionary(uniqueKeysWithValues: Tajika.planets.map {
                ($0, Astro.house(sign: positions[$0]!.signIndex, ascendantSign: ascendantSign))
            })
            strengths = try Dictionary(uniqueKeysWithValues: Tajika.planets.map {
                ($0, try PlanetaryStrength.panchavargiya(planet: $0, positions: positions))
            })
            let sun = positions["Sunce"]!.longitude
            combust = Dictionary(uniqueKeysWithValues: Tajika.planets.map { name in
                let point = positions[name]!
                let orb: Double
                switch name {
                case "Mars": orb = 17
                case "Merkur": orb = point.isRetrograde ? 12 : 14
                case "Jupiter": orb = 11
                case "Venera": orb = point.isRetrograde ? 8 : 10
                case "Saturn": orb = 15
                default: return (name, false)
                }
                return (name, abs(Astro.signedDifference(point.longitude - sun)) < orb)
            })
        }
        func aspect(_ first: String, _ second: String) -> Bool {
            hasSignAspect(positions[first]!, positions[second]!)
        }
        func strength(_ name: String) -> Double { strengths[name]!.total }
        func debilitated(_ name: String) -> Bool {
            positions[name]!.signIndex == (PlanetDignity.exaltation[name]!.0 + 6) % 12
        }
        func strongDignity(_ name: String) -> Bool {
            let point = positions[name]!
            if Astro.signLords[point.signIndex] == name { return true }
            // Every classical moolatrikona interval lies within an own or
            // exaltation sign. Their union needs no separate dignity ranking.
            let upper: Double = name == "Merkur" ? 15 : 30
            return point.signIndex == PlanetDignity.exaltation[name]!.0
                && point.degree > 0 && point.degree < upper
        }
    }
}
