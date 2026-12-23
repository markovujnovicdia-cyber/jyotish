import Foundation

extension Jaimini {
    public enum Origin: Hashable, Sendable {
        case house(Int), planet(String), karaka(Role)

        // BPHS 31: the origin itself must be a node, not merely occupied by one.
        public var reversed: Bool { self == .planet("Rahu") || self == .planet("Ketu") }
    }

    public func originSign(_ origin: Origin) -> Int? {
        switch origin {
        case .house(let n):
            guard let ascendant, (1...12).contains(n) else { return nil }
            return Self.sign(from: ascendant, position: n, reversed: false)
        case .planet(let name): return planets.first { $0.id == name }?.sign
        case .karaka(let role): return karakas.first { $0.role == role }?.planet.sign
        }
    }

    static func sign(from start: Int, position: Int, reversed: Bool) -> Int {
        NatalMath.modulo(start + (reversed ? -1 : 1) * (position - 1), 12)
    }

    public struct Side: Equatable, Sendable {
        public let position: Int
        public let sign: Int
        public let planets: [Planet]
    }

    public enum Outcome: String, Sendable {
        case empty = "Nema argale"
        case clear = "Bez zapreke"
        case prevails = "Argala prevladava"
        case obstructed = "Ometena argala"
        case partial = "Djelomična zapreka"
        case uncertain = "Ishod neodređen"
    }

    public struct Member: Identifiable, Equatable, Sendable {
        public let planet: Planet
        public let matches: [Planet]
        public let outcome: Outcome
        public var id: String { planet.id }
    }

    public struct Pair: Identifiable, Equatable, Sendable {
        public let argala: Side
        public let opposite: Side
        public let members: [Member]
        public var id: Int { argala.position }
        public var supplementary: Bool { id == 5 }
        public var qualifyingCount: Int { Set(members.flatMap { $0.matches.map(\.id) }).count }

        public var outcome: Outcome {
            if members.isEmpty { return .empty }
            let outcomes = Set(members.map(\.outcome))
            if outcomes.contains(.uncertain) { return .uncertain }
            if outcomes.contains(.obstructed) { return outcomes.count == 1 ? .obstructed : .partial }
            return outcomes.contains(.prevails) ? .prevails : .clear
        }

        // BPHS 31.2–10. Strength is a condition in the text, not a scoring
        // algorithm. Do not infer the exception from an unrelated strength table.
        init(argala: Side, opposite: Side, strongerArgala: Bool = false) {
            self.argala = argala
            self.opposite = opposite
            members = argala.planets.map { planet in
                let matches = opposite.planets.filter { other in
                    (planet.quarter == 1 && other.quarter == 4) ||
                    (planet.quarter == 2 && other.quarter == 3)
                }
                let result: Outcome
                if matches.isEmpty {
                    result = .clear
                } else if strongerArgala || argala.planets.count > opposite.planets.count {
                    result = .prevails
                } else if matches.count == 1 && argala.planets.filter({ $0.quarter == planet.quarter }).count == 1 {
                    // A unique directed pairing is the explicit special case of 31.10.
                    result = .obstructed
                } else {
                    // No arbitrary allocation of a shared blocker or composite strength.
                    result = .uncertain
                }
                return Member(planet: planet, matches: matches, outcome: result)
            }
        }
    }

    public struct Argala: Equatable, Sendable {
        public let pairs: [Pair]
        public let maleficsInThird: [Planet]
        public var viparita: Bool { maleficsInThird.count >= 3 }
    }

    public func argala(from origin: Origin) -> Argala? {
        guard missing.isEmpty, let start = originSign(origin) else { return nil }
        func side(_ n: Int) -> Side {
            let sign = Self.sign(from: start, position: n, reversed: origin.reversed)
            return Side(position: n, sign: sign, planets: occupants(of: sign))
        }
        let third = side(3)
        let pairs = [Pair(argala: side(2), opposite: side(12)),
                     Pair(argala: side(4), opposite: side(10)),
                     Pair(argala: side(11), opposite: third),
                     Pair(argala: side(5), opposite: side(9))]
        // BPHS 3.11. Association is by occupation of the same D1 sign.
        var malefics: Set<String> = ["Sunce", "Mars", "Saturn", "Rahu", "Ketu"]
        if let sun = planets.first(where: { $0.id == "Sunce" }),
           let moon = planets.first(where: { $0.id == "Mjesec" }),
           Astro.normalize(moon.position.longitude - sun.position.longitude) >= 180 {
            malefics.insert("Mjesec")
        }
        if third.planets.contains(where: { malefics.contains($0.id) }) {
            malefics.insert("Merkur")
        }
        return Argala(pairs: pairs, maleficsInThird: third.planets.filter { malefics.contains($0.id) })
    }
}
