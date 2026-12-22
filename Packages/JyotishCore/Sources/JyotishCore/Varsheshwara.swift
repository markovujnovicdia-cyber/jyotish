import Foundation

/// Numerical dignity helpers only. Interpretive planet labels are not generated.
enum PlanetDignity {
    static let friends: [String: Set<String>] = [
        "Sunce": ["Mjesec", "Mars", "Jupiter"], "Mjesec": ["Sunce", "Merkur"],
        "Mars": ["Sunce", "Mjesec", "Jupiter"], "Merkur": ["Sunce", "Venera"],
        "Jupiter": ["Sunce", "Mjesec", "Mars"], "Venera": ["Merkur", "Saturn"],
        "Saturn": ["Merkur", "Venera"]
    ]
    static let enemies: [String: Set<String>] = [
        "Sunce": ["Venera", "Saturn"], "Mjesec": [], "Mars": ["Merkur"], "Merkur": ["Mjesec"],
        "Jupiter": ["Merkur", "Venera"], "Venera": ["Sunce", "Mjesec"], "Saturn": ["Sunce", "Mjesec", "Mars"]
    ]
    static let exaltation: [String: (Int, Double)] = [
        "Sunce": (0, 10), "Mjesec": (1, 3), "Mars": (9, 28), "Merkur": (5, 15),
        "Jupiter": (3, 5), "Venera": (11, 27), "Saturn": (6, 20)
    ]
    static func classify(planet: String, signIndex: Int) -> String {
        guard let (exaltedSign, _) = exaltation[planet] else { return "neutralan" }
        if signIndex == exaltedSign { return "uzvišen" }
        if signIndex == (exaltedSign + 6) % 12 { return "pad" }
        let lord = Astro.signLords[signIndex]
        if lord == planet { return "vlastiti" }
        if friends[planet, default: []].contains(lord) { return "prijateljski" }
        if enemies[planet, default: []].contains(lord) { return "neprijateljski" }
        return "neutralan"
    }
    static func relationshipPoints(planet: String, lord: String, maximum: Double) -> Double {
        if planet == lord { return maximum }
        if friends[planet, default: []].contains(lord) { return maximum * 0.75 }
        if enemies[planet, default: []].contains(lord) { return maximum * 0.25 }
        return maximum * 0.5
    }
    static func uchcha(planet: String, longitude: Double) -> Double {
        guard let (sign, degree) = exaltation[planet] else { return 30 }
        let debilitated = Astro.normalize(Double(sign) * 30 + degree + 180)
        return abs(Astro.signedDifference(longitude - debilitated)) / 3
    }
}

public struct PanchaVargiyaBala: Codable, Equatable, Sendable {
    public let kshetra: Double
    public let uchcha: Double
    public let hadda: Double
    public let drekkana: Double
    public let navamsa: Double
    public var total: Double { (kshetra + uchcha + hadda + drekkana + navamsa) / 4 }

}

public struct VarsheshwaraCandidate: Codable, Equatable, Sendable, Identifiable {
    public let role: String
    public let planet: String
    public let strengthScore: Double
    public let aspectsAscendant: Bool
    public let bala: PanchaVargiyaBala
    public var id: String { role }
}

public struct VarsheshwaraResult: Codable, Equatable, Sendable {
    public let candidates: [VarsheshwaraCandidate]
    public let winner: VarsheshwaraCandidate?
    public var anyQualified: Bool { winner != nil }
}

public enum Varsheshwara {
    public static let triplicityDay = ["Sunce", "Venera", "Saturn", "Venera", "Jupiter", "Mjesec", "Merkur", "Mars", "Saturn", "Mars", "Jupiter", "Mjesec"]
    public static let triplicityNight = ["Jupiter", "Mjesec", "Merkur", "Mars", "Sunce", "Venera", "Saturn", "Venera", "Saturn", "Mars", "Jupiter", "Mjesec"]

    public static func calculate(natalAscendantSign: Int, munthaSign: Int,
                                  chart: Chart, isDaytime: Bool) throws -> VarsheshwaraResult {
        guard [natalAscendantSign, munthaSign].allSatisfy({ (0..<12).contains($0) }) else {
            throw TajikaError.invalidSign
        }
        try validate(chart: chart)
        let dayPlanet = chart.positions[isDaytime ? "Sunce" : "Mjesec"]!
        let definitions = [
            ("Janma Lagna Pati", Astro.signLords[natalAscendantSign]),
            ("Muntha Pati", Astro.signLords[munthaSign]),
            ("Varsha Lagna Pati", Astro.signLords[chart.ascendantSign]),
            ("Dina-Ratri Pati", Astro.signLords[dayPlanet.signIndex]),
            ("Tri-Rashi Pati", (isDaytime ? triplicityDay : triplicityNight)[chart.ascendantSign])
        ]
        return try evaluate(definitions: definitions, chart: chart)
    }

    private static func validate(chart: Chart) throws {
        guard chart.ascendantLongitude.isFinite, (0..<360).contains(chart.ascendantLongitude) else {
            throw TajikaError.invalidCoordinate
        }
        guard (0..<12).contains(chart.ascendantSign) else {
            throw TajikaError.invalidSign
        }
        for planet in Tajika.planets {
            guard let position = chart.positions[planet] else { throw TajikaError.missingPlanet(planet) }
            guard position.longitude.isFinite, (0..<360).contains(position.longitude) else { throw TajikaError.invalidCoordinate }
        }
    }

    /// Shared numerical election for callers with independently defined annual
    /// or monthly roles. This does not infer monthly candidate definitions.
    static func evaluate(definitions: [(String, String)], chart: Chart) throws -> VarsheshwaraResult {
        try validate(chart: chart)
        var candidates: [VarsheshwaraCandidate] = []
        for (role, planet) in definitions {
            guard Tajika.planets.contains(planet) else { throw TajikaError.invalidPlanet(planet) }
            let p = chart.positions[planet]!
            let strength = try PlanetaryStrength.panchavargiya(planet: planet, positions: chart.positions)
            let aspect = Tajika.aspect(signA: p.signIndex, signB: chart.ascendantSign)
            let qualifies = aspect != nil
            candidates.append(VarsheshwaraCandidate(role: role, planet: planet, strengthScore: strength.total,
                                                    aspectsAscendant: qualifies, bala: strength))
        }
        let winner = candidates.filter(\.aspectsAscendant).max { $0.bala.total < $1.bala.total }
        return VarsheshwaraResult(candidates: candidates, winner: winner)
    }
}
