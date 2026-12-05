import Foundation

public struct NatalYogaResult: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let familyID: String
    public let name: String
    public let meaning: String
    public let planets: [String]
    public let reference: String
    public let category: String
    public let isBaseClassification: Bool
    public init(id: String, familyID: String? = nil, name: String, meaning: String,
                planets: [String], reference: String = "Lagna", category: String = "",
                isBaseClassification: Bool = false) {
        self.id = id; self.familyID = familyID ?? id; self.name = name; self.meaning = meaning
        self.planets = planets; self.reference = reference; self.category = category
        self.isBaseClassification = isBaseClassification
    }
}

/// A separate natal/Parashari context. It never uses the annual Tajika
/// relation engine, changes ephemerides, or adds scores to natal Shadbala.
/// The single nature convention matches the existing Python yoga registry.
struct NatalYogaContext {
    let chart: Chart
    var positions: [String: PlanetPosition] { chart.positions }
    var ascendantSign: Int { chart.ascendantSign }
    static let planets = PlanetaryStrength.planets
    static let kendras: Set<Int> = [1, 4, 7, 10]
    static let trikonas: Set<Int> = [1, 5, 9]
    static let dusthanas: Set<Int> = [6, 8, 12]
    let atmakaraka: String
    let karakamsha: Int
    let arudhaSign: Int

    init(chart: Chart) throws {
        guard chart.ascendantLongitude.isFinite, (0..<360).contains(chart.ascendantLongitude) else {
            throw NatalCalculationError.nonFiniteLongitude
        }
        for name in Self.planets {
            guard let p = chart.positions[name] else { throw NatalCalculationError.missingPlanet(name) }
            guard p.name == name, p.longitude.isFinite, p.speed.isFinite,
                  (0..<360).contains(p.longitude) else { throw NatalCalculationError.nonFiniteLongitude }
        }
        for p in chart.positions.values {
            guard p.longitude.isFinite, p.speed.isFinite else { throw NatalCalculationError.nonFiniteLongitude }
        }
        self.chart = chart
        let ranked = Tajika.planets.sorted {
            let first = chart.positions[$0]!.degree, second = chart.positions[$1]!.degree
            if first != second { return first > second }
            return Tajika.planets.firstIndex(of: $0)! < Tajika.planets.firstIndex(of: $1)!
        }
        atmakaraka = ranked[0]
        karakamsha = try Varga.d9.signIndex(longitude: chart.positions[ranked[0]]!.longitude)
        arudhaSign = try SpecialPoints.arudha(houseSign: chart.ascendantSign, positions: chart.positions)
    }

    func sign(_ planet: String) -> Int { chart.positions[planet]!.signIndex }
    func longitude(_ planet: String) -> Double { chart.positions[planet]!.longitude }
    func degree(_ planet: String) -> Double { chart.positions[planet]!.degree }
    func referenceSign(_ reference: String = "Lagna") -> Int {
        switch reference {
        case "Chandra Lagna", "Mjesec": return sign("Mjesec")
        case "Surya", "Sunce": return sign("Sunce")
        case "Arudha Lagna": return arudhaSign
        case "Karakamsha": return karakamsha
        default: return ascendantSign
        }
    }
    func house(_ planet: String, reference: String = "Lagna") -> Int {
        Astro.house(sign: sign(planet), ascendantSign: referenceSign(reference))
    }
    func houseOf(_ planet: String, reference: String = "Lagna") -> Int { house(planet, reference: reference) }
    func houseLord(_ house: Int, reference: String = "Lagna") -> String {
        Astro.signLords[(referenceSign(reference) + house - 1) % 12]
    }
    func sameSign(_ a: String, _ b: String) -> Bool { sign(a) == sign(b) }
    func aspectSign(_ planet: String, _ target: Int, includeNodes: Bool = false) -> Bool {
        guard let point = positions[planet], Self.planets.contains(planet) || includeNodes else { return false }
        // The original registry counts every positive Graha Drishti fraction,
        // not only the special full aspects. Nodes are explicit opt-in only.
        return [3, 4, 5, 7, 8, 9, 10].contains(Astro.house(sign: target, ascendantSign: point.signIndex))
    }
    func aspect(_ from: String, _ to: String, includeNodes: Bool = false) -> Bool {
        guard let target = positions[to] else { return false }
        return aspectSign(from, target.signIndex, includeNodes: includeNodes)
    }
    func mutualAspect(_ a: String, _ b: String) -> Bool { aspect(a,b) && aspect(b,a) }
    func hasExchange(_ a: String, _ b: String) -> Bool {
        Astro.signLords[sign(a)] == b && Astro.signLords[sign(b)] == a
    }
    func dignity(_ planet: String) -> String { PlanetDignity.classify(planet: planet, signIndex: sign(planet)) }
    func isOwn(_ planet: String) -> Bool { dignity(planet) == "vlastiti" }
    func isExalted(_ planet: String) -> Bool { dignity(planet) == "uzvišen" }
    func isDebilitated(_ planet: String) -> Bool { dignity(planet) == "pad" }
    func isMoolatrikona(_ planet: String) -> Bool {
        let ranges: [String: (Int, Double, Double)] = ["Sunce":(4,0,20), "Mjesec":(1,4,20),
            "Mars":(0,0,12), "Merkur":(5,16,20), "Jupiter":(8,0,10), "Venera":(6,0,15), "Saturn":(10,0,20)]
        guard let r = ranges[planet] else { return false }
        return sign(planet) == r.0 && degree(planet) >= r.1 && degree(planet) <= r.2
    }
    func ownOrExalted(_ p: String) -> Bool { isOwn(p) || isExalted(p) || isMoolatrikona(p) }
    func isRetrograde(_ p: String) -> Bool { positions[p]!.isRetrograde }
    func isCombust(_ p: String) -> Bool {
        let orbs = ["Mjesec":12.0, "Mars":17, "Merkur":isRetrograde("Merkur") ? 12 : 14,
                    "Jupiter":11, "Venera":isRetrograde("Venera") ? 8 : 10, "Saturn":15]
        guard let orb = orbs[p] else { return false }
        return abs(Astro.signedDifference(longitude(p) - longitude("Sunce"))) <= orb
    }
    func isNaturalBenefic(_ p: String) -> Bool { ["Mjesec", "Merkur", "Jupiter", "Venera"].contains(p) }
    func isNaturalMalefic(_ p: String) -> Bool { ["Sunce", "Mars", "Saturn", "Rahu", "Ketu"].contains(p) }
    func navamsha(_ p: String) -> Int { try! Varga.d9.signIndex(longitude: longitude(p)) }
}
