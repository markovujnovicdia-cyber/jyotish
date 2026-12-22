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
    public let reason: String
    public var anyQualified: Bool { winner != nil }
}

public enum Varsheshwara {
    public static let triplicityDay = ["Sunce", "Venera", "Saturn", "Venera", "Jupiter", "Mjesec", "Merkur", "Mars", "Saturn", "Mars", "Jupiter", "Mjesec"]
    public static let triplicityNight = ["Jupiter", "Mjesec", "Merkur", "Mars", "Sunce", "Venera", "Saturn", "Venera", "Saturn", "Mars", "Jupiter", "Mjesec"]

    public static func calculate(natalAscendantSign: Int, munthaSign: Int,
                                  chart: Chart, isDaytime: Bool, natalChart: Chart? = nil) throws -> VarsheshwaraResult {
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
        return try evaluate(definitions: definitions, chart: chart, prior: natalChart)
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
    static func evaluate(definitions: [(String, String)], chart: Chart, prior: Chart? = nil) throws -> VarsheshwaraResult {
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
        // HR 5.8, pp. 461–465. Count offices, but compare each planet only once.
        func result(_ winner: VarsheshwaraCandidate?, _ reason: String) -> VarsheshwaraResult {
            VarsheshwaraResult(candidates: candidates, winner: winner, reason: reason)
        }
        let claims = Dictionary(grouping: candidates, by: \.planet)
        var seen = Set<String>()
        var finalists = candidates.filter { $0.aspectsAscendant && seen.insert($0.planet).inserted }
        guard !finalists.isEmpty else {
            guard let prior else { return result(nil, "Nema aspekta na lagnu. Nedostaje prethodna karta.") }
            try validate(chart: prior)
            let options = candidates.filter { c in
                c.role == "Muntha Pati" || c.role == definitions.dropFirst(2).first?.0 ||
                    Tajika.aspect(signA: prior.positions[c.planet]!.signIndex, signB: chart.ascendantSign) != nil
            }
            let names = Set(options.map(\.planet)).sorted()
            if names.count == 1 { return result(options.first, "Bez aspekta na lagnu svi prijedlozi daju isti planet.") }
            return result(nil, "Bez aspekta na lagnu. Za izbor između kandidata (\(names.joined(separator: ", "))) nedostaje potvrđena šesterostruka snaga prema Hāyanaratni 2.6.")
        }
        func retainStrongest(_ score: (VarsheshwaraCandidate) -> Double) {
            guard let best = finalists.map(score).max() else { return }
            finalists = finalists.filter { score($0) == best }
        }
        retainStrongest { $0.strengthScore }
        if finalists.count == 1 { return result(finalists.first, "Najveća pančavargija bala među planetima koji aspektiraju lagnu.") }
        retainStrongest { candidate in
            let sign = chart.positions[candidate.planet]!.signIndex
            return aspectWeight(from: sign, to: chart.ascendantSign)
        }
        if finalists.count == 1 { return result(finalists.first, "Pri jednakoj snazi odlučuje jači aspekt na lagnu.") }
        retainStrongest { Double(claims[$0.planet]!.count) }
        if finalists.count == 1 { return result(finalists.first, "Pri jednakom aspektu odlučuje veći broj uloga.") }
        for role in ["Dina-Ratri Pati", "Tri-Rashi Pati"] {
            if let office = candidates.first(where: { $0.role == role }),
               finalists.contains(where: { $0.planet == office.planet }) {
                return result(office, "Jednak broj uloga. Odlučuje \(role).")
            }
        }
        let contacts = try finalists.filter {
            $0.planet == "Mjesec" ? false : try Tajika.relation(chart.positions[$0.planet]!,chart.positions["Mjesec"]!).ithasala
        }
        if contacts.count == 1 { return result(contacts.first, "Odlučuje Ithasala s Mjesecom.") }
        if contacts.isEmpty, let asc = finalists.first(where: { $0.planet == Astro.signLords[chart.ascendantSign] }) {
            return result(asc, "Bez veze s Mjesecom odlučuje vladar lagne.")
        }
        return result(nil, "Nema jednoznačnog izbora među izjednačenim kandidatima.")
    }

    /// Samarasiṃha, HR 2.1. The direction is from the planet to the ascendant.
    static func aspectWeight(from: Int, to: Int) -> Double {
        switch (to - from + 12) % 12 {
        case 0,6: return 1
        case 4,8: return 0.75
        case 2: return 2.0 / 3
        case 10: return 1.0 / 6
        case 3,9: return 0.25
        default: return 0
        }
    }
}
