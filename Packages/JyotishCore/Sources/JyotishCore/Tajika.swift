import Foundation

public enum TajikaError: Error, LocalizedError {
    case invalidPlanet(String), missingPlanet(String), invalidCoordinate, invalidSign
    public var errorDescription: String? {
        switch self {
        case .invalidPlanet(let name): return "Planet nije dio sedam klasičnih Tajika planeta: \(name)."
        case .missingPlanet(let name): return "Nedostaje položaj planeta \(name)."
        case .invalidCoordinate: return "Tajika zahtijeva konačne koordinate i brzine."
        case .invalidSign: return "Indeks znaka mora biti između 0 i 11."
        }
    }
}

public struct TajikaRelation: Codable, Equatable, Sendable, Identifiable {
    public let planetA: String
    public let planetB: String
    public let faster: String
    public let slower: String
    public let aspect: String?
    public let orbDifference: Double
    public let combinedOrb: Double
    public let withinOrb: Bool
    public let isApplying: Bool
    public let isExact: Bool
    public let isSeparating: Bool
    public let relativeSpeed: Double
    /// Hāyanaratna 3.3–4. Geometric separation starts before classical separation.
    public var ithasala: Bool {
        withinOrb && (isExact || isApplying || (isSeparating && orbDifference < 1))
    }
    public var isarapha: Bool { withinOrb && isSeparating && orbDifference >= 1 }
    public var id: String { planetA + "/" + planetB }
}

public enum Tajika {
    public static let planets = ["Mjesec", "Merkur", "Venera", "Sunce", "Mars", "Jupiter", "Saturn"]
    public static let deeptamsha: [String: Double] = [
        "Sunce": 15, "Mjesec": 12, "Mars": 8, "Merkur": 7,
        "Jupiter": 9, "Venera": 7, "Saturn": 9
    ]
    private static let aspectBySignDistance = [
        0: "konjunkcija", 2: "sekstil", 10: "sekstil", 3: "kvadrat", 9: "kvadrat",
        4: "trigon", 8: "trigon", 6: "opozicija"
    ]
    private static let exactAngles: [String: Double] = [
        "konjunkcija": 0, "sekstil": 60, "kvadrat": 90, "trigon": 120, "opozicija": 180
    ]

    public static func aspect(signA: Int, signB: Int) -> String? {
        guard (0..<12).contains(signA), (0..<12).contains(signB) else { return nil }
        return aspectBySignDistance[((signB - signA) % 12 + 12) % 12]
    }

    public static func residual(longitudeA: Double, longitudeB: Double, aspect: String) -> Double {
        guard let angle = exactAngles[aspect] else { return 999 }
        let targets: [Double] = angle == 0 ? [0] : (angle == 180 ? [180] : [angle, -angle])
        let direction = Astro.signedDifference(longitudeB - longitudeA)
        // Python min(..., key=abs) retains the first target on a tie.
        var result = Astro.signedDifference(direction - targets[0])
        for target in targets.dropFirst() {
            let candidate = Astro.signedDifference(direction - target)
            if abs(candidate) < abs(result) { result = candidate }
        }
        return result
    }

    public static func relation(_ a: PlanetPosition, _ b: PlanetPosition) throws -> TajikaRelation {
        guard a.name != b.name, let oa = deeptamsha[a.name], let ob = deeptamsha[b.name] else {
            throw TajikaError.invalidPlanet(a.name == b.name || deeptamsha[a.name] == nil ? a.name : b.name)
        }
        guard (0..<360).contains(a.longitude), (0..<360).contains(b.longitude),
              a.speed.isFinite, b.speed.isFinite else { throw TajikaError.invalidCoordinate }
        let faster = abs(a.speed) >= abs(b.speed) ? a : b
        let slower = faster.name == a.name ? b : a
        let aspect = aspect(signA: a.signIndex, signB: b.signIndex)
        let gap = b.degree - a.degree
        let relative = b.speed - a.speed
        let orb = min(oa, ob)
        return TajikaRelation(planetA: a.name, planetB: b.name, faster: faster.name, slower: slower.name,
            aspect: aspect, orbDifference: abs(gap), combinedOrb: orb,
            withinOrb: aspect != nil && abs(gap) <= orb,
            isApplying: aspect != nil && gap * relative < 0,
            isExact: aspect != nil && gap == 0,
            isSeparating: aspect != nil && gap * relative > 0, relativeSpeed: relative)
    }

    public static func relations(positions: [String: PlanetPosition]) throws -> [TajikaRelation] {
        var result: [TajikaRelation] = []
        for (index, name) in planets.enumerated() {
            guard let a = positions[name], a.name == name else { throw TajikaError.missingPlanet(name) }
            for other in planets.dropFirst(index + 1) {
                guard let b = positions[other], b.name == other else { throw TajikaError.missingPlanet(other) }
                result.append(try relation(a, b))
            }
        }
        return result
    }
}
