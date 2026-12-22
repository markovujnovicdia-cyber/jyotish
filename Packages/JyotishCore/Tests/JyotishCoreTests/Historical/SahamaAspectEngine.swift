import Foundation
@testable import JyotishCore

/// One calculation: the sign-restricted method Balabhadra calls most proper,
/// including the separately stated Samarasiṃha sextile adjustment. It is not
/// combined with the different continuous Saṃjñātantra interpolation.
public enum SahamaAspectConvention: String, Codable, CaseIterable, Sendable {
    case balabhadraTuka
}

public enum SahamaAspectKind: String, Codable, Sendable {
    case conjunction, sextile, square, trine, opposition
    public var label: String {
        switch self {
        case .conjunction: return "Konjunkcija"
        case .sextile: return "Sekstil"
        case .square: return "Kvadrat"
        case .trine: return "Trigon"
        case .opposition: return "Opozicija"
        }
    }
}

public enum SahamaAspectNature: String, Codable, Sendable {
    case friendly, hostile, conditional, none
}

/// This names Balabhadra's own orientation, not a reconstruction of the
/// historical Arabic/Hellenistic definition. Gansten notes the difference.
public enum SahamaAspectHand: String, Codable, Sendable {
    case dexterBalabhadra, sinisterBalabhadra, undirected
}

public enum SahamaPlanetNature: String, Codable, Sendable {
    case benefic, malefic, unknown
}

public enum SahamaAspectMotion: String, Codable, Sendable {
    case applying, exact, separating, stationary
}

public enum SahamaAspectEffect: String, Codable, Sendable {
    case supportive, adverse, contextDependent, unknown
}

public enum SahamaLordRelationship: String, Codable, Sendable {
    case same, friendly, neutral, hostile, unknown
}

public struct SahamaPlanetAspect: Codable, Equatable, Sendable, Identifiable {
    public let planet: String
    public let targetLongitude: Double
    /// Nearest physical classical angle, independently of zodiac sign contact.
    public let kind: SahamaAspectKind
    public let angle: Double
    public let signAspectKind: SahamaAspectKind?
    public let signDistance: Int
    public let signedOffset: Double
    public let offset: Double
    public let strength: Double
    public let ownOrb: Double
    public let withinOwnOrb: Bool
    /// Orb measured from the angle named by the actual sign relation. Near a
    /// sign boundary this may differ from the nearest physical aspect.
    public let signOffset: Double?
    public let withinSignOrb: Bool
    public let hand: SahamaAspectHand
    public let planetNature: SahamaPlanetNature
    public let aspectNature: SahamaAspectNature
    public let relationshipToLord: SahamaLordRelationship
    public let motion: SahamaAspectMotion
    public let speed: Double
    public let effect: SahamaAspectEffect
    /// The 1 or 1/2 modification in Tājikasāra61/Vāmana affects the quality
    /// contribution, never the numerical geometric strength. Nil for a
    /// conjunction, whose result requires a separate dignity assessment.
    public let effectFraction: Double?
    public let convention: SahamaAspectConvention
    public let sources: [SahamaSourceReference]
    public var id: String { planet }
    public var isSignAspect: Bool { signAspectKind != nil }
    public var isConjunction: Bool { signAspectKind == .conjunction }
    public var effectiveSignContact: Bool { isSignAspect && withinSignOrb }
}

public enum SahamaAspectEngine {
    public static let orbs: [String: Double] = [
        "Sunce": 15, "Mjesec": 12, "Mars": 8, "Merkur": 7,
        "Jupiter": 9, "Venera": 7, "Saturn": 9
    ]

    /// Technical floating-point equality only, not a traditional orb or a
    /// station-speed cutoff. Exact zero speed is stationary.
    public static let equalityTolerance = 1e-9

    public static func analyze(
        positions: [String: PlanetPosition], targetLongitude: Double,
        targetLord: String? = nil,
        convention: SahamaAspectConvention = .balabhadraTuka
    ) throws -> [SahamaPlanetAspect] {
        try PlanetaryStrength.planets.compactMap { name in
            guard let point = positions[name] else { return nil }
            return try analyze(planet: point, targetLongitude: targetLongitude,
                               positions: positions, targetLord: targetLord, convention: convention)
        }
    }

    public static func analyze(
        planet: PlanetPosition, targetLongitude: Double,
        positions: [String: PlanetPosition], targetLord: String? = nil,
        convention: SahamaAspectConvention = .balabhadraTuka
    ) throws -> SahamaPlanetAspect {
        guard targetLongitude.isFinite, planet.longitude.isFinite,
              planet.speed.isFinite, let orb = orbs[planet.name] else {
            throw TajikaError.invalidCoordinate
        }
        let target = Astro.normalize(targetLongitude)
        let distance = Astro.normalize(target - planet.longitude)
        let signs = (Int(target / 30) - planet.signIndex + 12) % 12
        let signKind = aspectKind(signDistance: signs)
        let angles: [(Double, SahamaAspectKind)] = [
            (0, .conjunction), (60, .sextile), (90, .square), (120, .trine),
            (180, .opposition), (240, .trine), (270, .square), (300, .sextile)
        ]
        let nearest = angles.min {
            abs(Astro.signedDifference(distance - $0.0)) < abs(Astro.signedDifference(distance - $1.0))
        }!
        let signedOffset = Astro.signedDifference(planet.longitude + nearest.0 - target)
        let offset = abs(signedOffset)
        let signOffset = signKind.map { _ in abs(Astro.signedDifference(distance - Double(signs * 30))) }
        let motion: SahamaAspectMotion
        if offset <= equalityTolerance { motion = .exact }
        else if planet.speed == 0 { motion = .stationary }
        else { motion = signedOffset * planet.speed < 0 ? .applying : .separating }

        let nature = nature(of: planet.name, positions: positions)
        let aspectNature = signKind.map(Self.aspectNature(of:)) ?? .none
        let effect: SahamaAspectEffect
        let fraction: Double?
        if signKind == .conjunction {
            effect = .contextDependent; fraction = nil
        } else if signKind == nil || nature == .unknown {
            effect = .unknown; fraction = nil
        } else {
            effect = nature == .benefic ? .supportive : .adverse
            fraction = (nature == .benefic && aspectNature == .friendly)
                || (nature == .malefic && aspectNature == .hostile) ? 1 : 0.5
        }
        let hand: SahamaAspectHand
        if nearest.1 == .conjunction || nearest.1 == .opposition { hand = .undirected }
        else { hand = distance < 180 ? .dexterBalabhadra : .sinisterBalabhadra }
        return SahamaPlanetAspect(
            planet: planet.name, targetLongitude: target, kind: nearest.1, angle: nearest.0,
            signAspectKind: signKind, signDistance: signs, signedOffset: signedOffset,
            offset: offset, strength: try numericalStrength(distance: distance, convention: convention),
            ownOrb: orb, withinOwnOrb: offset <= orb,
            signOffset: signOffset, withinSignOrb: signOffset.map { $0 <= orb } ?? false, hand: hand,
            planetNature: nature, aspectNature: aspectNature,
            relationshipToLord: relationship(planet: planet.name, lord: targetLord, positions: positions),
            motion: motion, speed: planet.speed, effect: effect, effectFraction: fraction,
            convention: convention, sources: [numericalSource(convention), signSource, handSource,
                                              orbSource, natureSource, effectSource, friendshipSource,
                                              motionSource]
        )
    }

    /// Directed target-minus-planet longitude, in degrees. The interpolation
    /// below is the actual textual algorithm, not a linear distance-to-orb
    /// score. Nonzero continuous values do not create a sign aspect.
    public static func numericalStrength(
        distance: Double, convention: SahamaAspectConvention = .balabhadraTuka
    ) throws -> Double {
        guard distance.isFinite else { throw TajikaError.invalidCoordinate }
        let angle = Astro.normalize(distance)
        let sign = Int(angle / 30), degree = angle - Double(sign * 30)
        let value: Double
        switch sign {
        case 0, 6: value = 60 - 2 * degree
        case 2: value = 40 - 4 * degree / 3
        case 10: value = 10 - degree / 3
        case 3, 9: value = 30 - degree
        case 4, 8: value = 45 - 1.5 * degree
        default: value = 0
        }
        return max(0, min(60, value))
    }

    public static func aspectKind(signDistance: Int) -> SahamaAspectKind? {
        switch (signDistance % 12 + 12) % 12 {
        case 0: return .conjunction
        case 2, 10: return .sextile
        case 3, 9: return .square
        case 4, 8: return .trine
        case 6: return .opposition
        default: return nil
        }
    }

    public static func aspectNature(of kind: SahamaAspectKind) -> SahamaAspectNature {
        switch kind {
        case .sextile, .trine: return .friendly
        case .square, .opposition: return .hostile
        case .conjunction: return .conditional
        }
    }

    /// Vāmana, quoted in Hāyanaratna1.5: waning Moon and Mercury joined to
    /// malefics are malefic. "Joined" is evaluated at sign level, explicitly
    /// separately from the numerical aspect/orb calculation. Exact new/full
    /// phase is left unknown rather than inventing a boundary convention.
    public static func nature(of planet: String, positions: [String: PlanetPosition]) -> SahamaPlanetNature {
        switch planet {
        case "Sunce", "Mars", "Saturn", "Rahu": return .malefic
        case "Jupiter", "Venera": return .benefic
        case "Mjesec":
            guard let moon = positions["Mjesec"], let sun = positions["Sunce"] else { return .unknown }
            let phase = Astro.normalize(moon.longitude - sun.longitude)
            if phase == 0 || phase == 180 { return .unknown }
            return phase < 180 ? .benefic : .malefic
        case "Merkur":
            guard let mercury = positions["Merkur"] else { return .unknown }
            var malefics = ["Sunce", "Mars", "Saturn", "Rahu"]
            if nature(of: "Mjesec", positions: positions) == .malefic { malefics.append("Mjesec") }
            return malefics.contains { positions[$0]?.signIndex == mercury.signIndex } ? .malefic : .benefic
        default: return .unknown
        }
    }

    public static func relationship(
        planet: String, lord: String?, positions: [String: PlanetPosition]
    ) -> SahamaLordRelationship {
        guard let lord, let point = positions[planet], let ruler = positions[lord] else { return .unknown }
        if planet == lord { return .same }
        let signs = (ruler.signIndex - point.signIndex + 12) % 12
        switch signs {
        case 2, 4, 8, 10: return .friendly
        case 0, 3, 6, 9: return .hostile
        default: return .neutral
        }
    }

    public static func numericalSource(_ convention: SahamaAspectConvention) -> SahamaSourceReference {
        SahamaSourceReference(id: "haya-2.3-tuka", author: "Tuka / Balabhadra",
            chapter: "2.3", passage: "Tājikamuktāvali40–41", pages: "177–179",
            note: "Metoda po mjestu aspekta; uključena je izričita Samarasiṃhina prilagodba sekstila.")
    }

    public static let signSource = SahamaSourceReference(id: "haya-2.1-aspects", chapter: "2.1", pages: "161–165")
    public static let handSource = SahamaSourceReference(id: "haya-2.2-hand", chapter: "2.2", pages: "169–171",
        note: "Balabhadrino tumačenje; razlikuje se od povijesnog značenja termina, kako navodi Ganstenova bilješka15.")
    public static let orbSource = SahamaSourceReference(id: "haya-3.1-orbs", chapter: "3.1 / 2.1", passage: "Saṃjñātantra2.14", pages: "251 / 167",
        note: "Vlastiti planetarni orbis; sahami nije dodijeljen vlastiti orbis.")
    public static let natureSource = SahamaSourceReference(id: "haya-1.5-nature", author: "Vāmana / Balabhadra", chapter: "1.5", pages: "107",
        note: "Merkurova pridruženost malefiku čita se kao isti znak; priroda Mjeseca prema rastu/opadanju.")
    public static let effectSource = SahamaSourceReference(id: "haya-2.1-effect", author: "Vāmana / Tājikasāra / Balabhadra",
        chapter: "2.1", passage: "Tājikasāra61", pages: "167–169",
        note: "Suprotna kombinacija prirode planeta i aspekta daje polovicu učinka; geometrijska snaga ostaje zasebna.")
    public static let friendshipSource = SahamaSourceReference(id: "haya-2.4-friendship", author: "Romaka / Balabhadra",
        chapter: "2.4", pages: "181–183")
    public static let motionSource = SahamaSourceReference(id: "sahama-fixed-point-motion", work: "Geometrija fiksne točke",
        author: "Matematički izračun", chapter: "Primjena / separacija",
        note: "Iz stvarne brzine planeta. Podatak ne prenosi planetarne yoge na sahamu niti sam povećava klasičnu snagu.")
}
