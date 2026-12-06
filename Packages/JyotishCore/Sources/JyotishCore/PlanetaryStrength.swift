import Foundation

public enum PanchavargiyaConvention: String, Codable, Sendable {
    case legacyPython
    /// Chart-relative Tajika friendship, PL9 Hudda bounds and Chaldean faces.
    case tajika
}

/// Four independently earned five-point Harsha components; maximum 20.
public struct HarshaBala: Codable, Equatable, Sendable {
    public let first: Int
    public let second: Int
    public let third: Int
    public let fourth: Int
    public var total: Int { first + second + third + fourth }
}

/// Uchcha Bala is one Shadbala component, not a total or an SB ratio.
/// The dignity label uses ordinary sign dignity and must not be presented as
/// Parashara's Light's compound "Status" column. The boolean flags distinguish
/// own and exaltation signs, which can coincide for Mercury.
public struct PlanetaryStrengthRow: Codable, Equatable, Sendable, Identifiable {
    public let planet: String
    public let dignity: String
    public let isOwnSign: Bool
    public let isExalted: Bool
    public let isDebilitated: Bool
    public let uchchaBala: Double
    public let panchavargiya: PanchaVargiyaBala
    public let harsha: HarshaBala
    public var id: String { planet }
}

public enum PlanetaryStrength {
    public static let planets = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]

    // PL9 Tajika Hudda, expressed as inclusive upper boundaries in each sign.
    // Numerical table facts are independently described by rhuan28/ganaka,
    // commit 08589fa0c0b2b75bb4c99303016f1c651f610035,
    // docs/spec/time/varshaphala.md and varshaphala/strengths.ts.
    // These are not interchangeable with a generic Egyptian-terms table.
    private static let bounds: [[(Double, String)]] = [
        [(6,"Jupiter"),(12,"Venera"),(20,"Merkur"),(25,"Mars"),(30,"Saturn")],
        [(8,"Venera"),(14,"Merkur"),(22,"Jupiter"),(27,"Saturn"),(30,"Mars")],
        [(6,"Merkur"),(12,"Venera"),(17,"Jupiter"),(24,"Mars"),(30,"Saturn")],
        [(7,"Mars"),(13,"Venera"),(19,"Merkur"),(26,"Jupiter"),(30,"Saturn")],
        [(6,"Jupiter"),(11,"Venera"),(18,"Saturn"),(24,"Merkur"),(30,"Mars")],
        [(7,"Merkur"),(17,"Venera"),(21,"Jupiter"),(28,"Mars"),(30,"Saturn")],
        [(6,"Saturn"),(14,"Merkur"),(21,"Jupiter"),(28,"Venera"),(30,"Mars")],
        [(7,"Mars"),(11,"Venera"),(19,"Merkur"),(24,"Jupiter"),(30,"Saturn")],
        [(12,"Jupiter"),(17,"Venera"),(21,"Merkur"),(26,"Mars"),(30,"Saturn")],
        [(7,"Merkur"),(14,"Jupiter"),(22,"Venera"),(26,"Saturn"),(30,"Mars")],
        [(7,"Venera"),(13,"Merkur"),(20,"Jupiter"),(25,"Mars"),(30,"Saturn")],
        [(12,"Venera"),(16,"Jupiter"),(19,"Merkur"),(28,"Mars"),(30,"Saturn")]
    ]
    // Aries starts with Mars; the Chaldean sequence continues through all 36
    // decans. These are faces, not Parashari D3 sign lords.
    private static let faceSequence = ["Mars", "Sunce", "Venera", "Merkur", "Mjesec", "Saturn", "Jupiter"]
    private static let masculine: Set<String> = ["Sunce", "Mars", "Jupiter"]
    private static let feminineHouses: Set<Int> = [1, 2, 3, 7, 8, 9]
    private static let joyHouse = ["Sunce": 9, "Mjesec": 3, "Mars": 6, "Merkur": 1,
                                  "Jupiter": 11, "Venera": 12, "Saturn": 12]

    /// All seven classical planets in a fixed display order. Nodes have no
    /// Panchavargiya/Harsha scores. Chart positions may contain the nodes, but
    /// they never contribute to these strengths.
    public static func calculate(chart: Chart, isDaytime: Bool) throws -> [PlanetaryStrengthRow] {
        guard chart.ascendantLongitude.isFinite, (0..<360).contains(chart.ascendantLongitude) else {
            throw TajikaError.invalidCoordinate
        }
        try validate(chart.positions)
        return try planets.map { name in
            let position = chart.positions[name]!
            let exaltedSign = PlanetDignity.exaltation[name]!.0
            return PlanetaryStrengthRow(
                planet: name,
                dignity: PlanetDignity.classify(planet: name, signIndex: position.signIndex),
                isOwnSign: Astro.signLords[position.signIndex] == name,
                isExalted: position.signIndex == exaltedSign,
                isDebilitated: position.signIndex == (exaltedSign + 6) % 12,
                uchchaBala: PlanetDignity.uchcha(planet: name, longitude: position.longitude),
                panchavargiya: try panchavargiyaValidated(planet: name, positions: chart.positions),
                harsha: harsha(planet: name, position: position, ascendantSign: chart.ascendantSign,
                               isDaytime: isDaytime)
            )
        }
    }

    /// The planetary relationships are obtained from this chart's Rashi
    /// positions, including when evaluating a face, bound or Navamsha lord.
    public static func panchavargiya(planet: String, positions: [String: PlanetPosition]) throws -> PanchaVargiyaBala {
        guard planets.contains(planet) else { throw TajikaError.invalidPlanet(planet) }
        try validate(positions)
        return try panchavargiyaValidated(planet: planet, positions: positions)
    }

    private static func validate(_ positions: [String: PlanetPosition]) throws {
        for name in planets {
            guard let position = positions[name] else { throw TajikaError.missingPlanet(name) }
            guard position.name == name else { throw TajikaError.invalidPlanet(position.name) }
            guard position.longitude.isFinite, position.speed.isFinite,
                  (0..<360).contains(position.longitude) else { throw TajikaError.invalidCoordinate }
        }
    }

    private static func panchavargiyaValidated(planet: String, positions: [String: PlanetPosition]) throws -> PanchaVargiyaBala {
        let position = positions[planet]!
        let sign = position.signIndex
        let degree = position.degree
        let kshetra = relationshipPoints(planet: planet, lord: Astro.signLords[sign],
                                         maximum: 30, positions: positions)
        let haddaLord = huddaLord(sign: sign, degree: degree)
        let hadda = relationshipPoints(planet: planet, lord: haddaLord, maximum: 15, positions: positions)
        let faceLord = decanLord(sign: sign, degree: degree)
        let drekkana = relationshipPoints(planet: planet, lord: faceLord, maximum: 10, positions: positions)
        let navamsaSign = try Varga.d9.signIndex(longitude: position.longitude)
        let navamsa = relationshipPoints(planet: planet, lord: Astro.signLords[navamsaSign],
                                         maximum: 5, positions: positions)
        return PanchaVargiyaBala(
            kshetra: kshetra, uchcha: PlanetDignity.uchcha(planet: planet, longitude: position.longitude) / 3,
            hadda: hadda, drekkana: drekkana, navamsa: navamsa
        )
    }

    /// Validated callers supply a Rashi sign and a degree in 0..<30. PL9
    /// assigns the exact end of a Hudda to the preceding term.
    static func huddaLord(sign: Int, degree: Double) -> String {
        bounds[sign].first(where: { degree <= $0.0 })!.1
    }

    /// Validated callers supply a sign and a degree in 0..<30. These are
    /// Tajika faces: Hayanaratna 2.5, pp. 191–193, not Parashari D3 lords.
    static func decanLord(sign: Int, degree: Double) -> String {
        faceSequence[(sign * 3 + min(Int(degree / 10), 2)) % faceSequence.count]
    }

    private static func relationshipPoints(planet: String, lord: String, maximum: Double,
                                            positions: [String: PlanetPosition]) -> Double {
        if planet == lord { return maximum }
        let distance = (positions[lord]!.signIndex - positions[planet]!.signIndex + 12) % 12
        switch distance {
        case 2, 4, 8, 10: return maximum * 0.75 // 3/5/9/11: friendly Tajika aspects.
        case 0, 3, 6, 9: return maximum * 0.25 // 1/4/7/10: inimical Tajika aspects.
        default: return maximum * 0.5 // 2/6/8/12: neutral.
        }
    }

    private static func harsha(planet: String, position: PlanetPosition, ascendantSign: Int,
                                isDaytime: Bool) -> HarshaBala {
        let house = Astro.house(sign: position.signIndex, ascendantSign: ascendantSign)
        let own = Astro.signLords[position.signIndex] == planet
        let exalted = PlanetDignity.exaltation[planet]!.0 == position.signIndex
        let isMasculine = masculine.contains(planet)
        let genderHouse = isMasculine ? !feminineHouses.contains(house) : feminineHouses.contains(house)
        return HarshaBala(
            first: joyHouse[planet] == house ? 5 : 0,
            second: own || exalted ? 5 : 0,
            third: genderHouse ? 5 : 0,
            fourth: isMasculine == isDaytime ? 5 : 0
        )
    }
}
