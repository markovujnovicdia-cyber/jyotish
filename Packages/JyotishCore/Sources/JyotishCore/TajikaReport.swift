import Foundation

/// One unordered planet pair and all distinct helpers satisfying the current
/// supported condition. A global condition has no pair/helpers and names all
/// seven classical planets as participants.
public struct TajikaYogaFormation: Codable, Equatable, Sendable, Identifiable {
    public let pair: [String]
    public let helpers: [String]
    public let participants: [String]
    public var id: String {
        pair.isEmpty ? "chart" : pair.joined(separator: "/") + "|" + helpers.joined(separator: "/")
    }
}

/// Only active groups are returned. Each pair occurs once in a group, with
/// qualifying helpers collected in that formation rather than duplicated rows.
public struct TajikaYogaGroup: Codable, Equatable, Sendable, Identifiable {
    public let name: String
    public let formations: [TajikaYogaFormation]
    public var id: String { name }
}

extension Tajika {
    /// Conditions not validated for the PL-facing chart-wide report. The
    /// supplied reference disagrees with the legacy transfer/affliction/strength
    /// predicates; the remaining names require undefined strength rules or
    /// question-lord context. An omitted condition is unconfirmed, not absent.
    /// Legacy selected-pair calculations remain available separately.
    public static let legacyChartWideYogaLimitations = [
        "Nakta", "Yamaya", "Gairi-Kambula", "Khallasara", "Radda",
        "Duparikutha", "Duttota", "Tambira", "Kutta", "Durupha"
    ]
    /// Unconfirmed families in the app's explicit PL9 report. The new primary
    /// reports contain positive Nakata/Yamaya observations; unsupported does
    /// not mean absent.
    public static let chartWideYogaLimitations = [
        "Nakta", "Yamaya", "Gairi-Kambula", "Khallasara", "Duttota", "Tambira", "Kutta", "Durupha"
    ]

    /// Active conditions without selecting a question, house or question-lord
    /// pair. The explicit `.parasharaLight` case selects the app's coherent
    /// eight-family report. Earlier conventions retain the six-family pipeline
    /// below for regression comparisons; their additional selected-pair proxies
    /// are never substituted for the app's unconfirmed conditions.
    public static func activeYogas(
        positions: [String: PlanetPosition], ascendantSign: Int,
        speedConvention: TajikaSpeedConvention = .ephemeris,
        aspectConvention: TajikaAspectConvention = .longitudeBothOrbs
    ) throws -> [TajikaYogaGroup] {
        guard (0..<12).contains(ascendantSign) else { throw TajikaError.invalidSign }
        try validateReportPositions(positions)
        if aspectConvention == .parasharaLight {
            return try PL9Tajika.activeYogas(positions: positions, ascendantSign: ascendantSign)
        }
        let order = [
            "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Manau", "Kambula"
        ]
        let generic: Set<String> = [
            "Manau", "Kambula"
        ]
        var groups: [String: [TajikaYogaFormation]] = [:]

        func add(_ name: String, pair: [String], helpers: [String] = []) {
            let canonicalPair = planets.filter { pair.contains($0) }
            let canonicalHelpers = planets.filter { helpers.contains($0) && !canonicalPair.contains($0) }
            let participants = canonicalPair.isEmpty ? planets : canonicalPair + canonicalHelpers
            let formation = TajikaYogaFormation(pair: canonicalPair, helpers: canonicalHelpers,
                                                participants: participants)
            // Canonical identity also prevents a mediator already in the pair
            // from appearing twice in the participating-planet list.
            if !(groups[name] ?? []).contains(where: { $0.id == formation.id }) {
                groups[name, default: []].append(formation)
            }
        }

        for (index, firstName) in planets.enumerated() {
            for secondName in planets.dropFirst(index + 1) {
                let pair = [firstName, secondName]
                let first = positions[firstName]!, second = positions[secondName]!
                let direct = try analyze(first, second, speedConvention: speedConvention,
                                         aspectConvention: aspectConvention)
                let hasDirectAspect = direct.aspect != nil && direct.withinOrb
                if hasDirectAspect && direct.isApplying { add("Ithasala", pair: pair) }
                if hasDirectAspect && direct.isSeparating { add("Isarapha", pair: pair) }

                // Only the externally supported predicates from this legacy
                // API enter the PL-facing chart-wide report. Its other
                // predicates are not evidence of an equivalent PL condition.
                let predicates = try karyeshaYogas(
                    lagnesha: firstName, karyesha: secondName, positions: positions,
                    ascendantSign: ascendantSign, speedConvention: speedConvention,
                    aspectConvention: aspectConvention
                )
                for predicate in predicates where predicate.applicable && predicate.found && generic.contains(predicate.name) {
                    let helpers = predicate.participants.filter { !pair.contains($0) }
                    add(predicate.name, pair: pair, helpers: helpers)
                }
            }
        }

        for predicate in try globalYogas(positions: positions, ascendantSign: ascendantSign,
                                          speedConvention: speedConvention,
                                          aspectConvention: aspectConvention)
            where predicate.found && ["Ishkavala", "Induvara"].contains(predicate.name) {
            add(predicate.name, pair: [])
        }
        return order.compactMap { name in
            guard let formations = groups[name], !formations.isEmpty else { return nil }
            return TajikaYogaGroup(name: name, formations: formations)
        }
    }

    private static func validateReportPositions(_ positions: [String: PlanetPosition]) throws {
        for name in planets {
            guard let position = positions[name] else { throw TajikaError.missingPlanet(name) }
            guard position.name == name else { throw TajikaError.invalidPlanet(position.name) }
            guard position.longitude.isFinite, position.speed.isFinite,
                  (0..<360).contains(position.longitude) else { throw TajikaError.invalidCoordinate }
        }
    }

}
