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
    /// These names are intentionally not inferred by scanning arbitrary pairs.
    /// Tambira/Durupha/Kutta require question-lord context or unsupported rules;
    /// Gairi-Kambula and the report's Khallasara require undefined Moon-strength
    /// conditions. The existing global void-Moon proxy is not substituted for
    /// the report's pair-dependent Khallasara definition.
    public static let chartWideYogaLimitations = [
        "Gairi-Kambula", "Khallasara", "Tambira", "Kutta", "Durupha"
    ]

    /// Active numerical conditions across the seven classical planets, without
    /// selecting a question, house or Lagnesha/Karyesha pair. This scans generic
    /// pair conditions only; it does not claim all sixteen PL9 yogas are known.
    ///
    /// Nakta/Yamaya require no operative direct aspect, including an exact one.
    /// Their legacy selected-pair exact-aspect edge remains unchanged in
    /// `karyeshaYogas`. Helper/strength predicates otherwise preserve the
    /// supported kernel, whose remaining PL9 differences are documented.
    public static func activeYogas(
        positions: [String: PlanetPosition], ascendantSign: Int,
        speedConvention: TajikaSpeedConvention = .ephemeris,
        aspectConvention: TajikaAspectConvention = .longitudeBothOrbs
    ) throws -> [TajikaYogaGroup] {
        guard (0..<12).contains(ascendantSign) else { throw TajikaError.invalidSign }
        try validateReportPositions(positions)
        let order = [
            "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Nakta", "Yamaya",
            "Manau", "Kambula", "Radda", "Duparikutha", "Duttota"
        ]
        let generic: Set<String> = [
            "Nakta", "Yamaya", "Manau", "Kambula", "Radda", "Duparikutha", "Duttota"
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

                // Generic predicates can be evaluated for any distinct pair.
                // The question-lord predicates returned by this existing API
                // are deliberately excluded from the chart-wide scan.
                let predicates = try karyeshaYogas(
                    lagnesha: firstName, karyesha: secondName, positions: positions,
                    ascendantSign: ascendantSign, speedConvention: speedConvention,
                    aspectConvention: aspectConvention
                )
                for predicate in predicates where predicate.applicable && predicate.found && generic.contains(predicate.name) {
                    var helpers = predicate.participants.filter { !pair.contains($0) }
                    if predicate.name == "Nakta" || predicate.name == "Yamaya" {
                        // An exact or stationary in-orb direct aspect is still
                        // an aspect; it cannot satisfy the no-direct-aspect rule.
                        guard !hasDirectAspect else { continue }
                        helpers = try reportTransferHelpers(
                            pair: pair, positions: positions, faster: predicate.name == "Nakta",
                            speedConvention: speedConvention, aspectConvention: aspectConvention
                        )
                    } else if predicate.name == "Duttota" {
                        helpers = try reportDuttotaHelpers(
                            pair: pair, positions: positions, speedConvention: speedConvention,
                            aspectConvention: aspectConvention
                        )
                    }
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

    /// Enumerate every mediator accepted by the supported transfer predicate;
    /// the selected-pair kernel only retains its first matching mediator.
    private static func reportTransferHelpers(
        pair: [String], positions: [String: PlanetPosition], faster: Bool,
        speedConvention: TajikaSpeedConvention, aspectConvention: TajikaAspectConvention
    ) throws -> [String] {
        let firstRank = planets.firstIndex(of: pair[0])!
        let secondRank = planets.firstIndex(of: pair[1])!
        var helpers: [String] = []
        for (rank, name) in planets.enumerated() where !pair.contains(name) {
            let correctRank = faster ? rank < firstRank && rank < secondRank : rank > firstRank && rank > secondRank
            guard correctRank else { continue }
            let first = try analyze(positions[name]!, positions[pair[0]]!, speedConvention: speedConvention,
                                    aspectConvention: aspectConvention)
            let second = try analyze(positions[name]!, positions[pair[1]]!, speedConvention: speedConvention,
                                     aspectConvention: aspectConvention)
            if first.aspect != nil && first.withinOrb && second.aspect != nil && second.withinOrb {
                helpers.append(name)
            }
        }
        return helpers
    }

    private static func reportDuttotaHelpers(
        pair: [String], positions: [String: PlanetPosition],
        speedConvention: TajikaSpeedConvention, aspectConvention: TajikaAspectConvention
    ) throws -> [String] {
        var helpers: [String] = []
        for name in planets where !pair.contains(name) {
            let helper = positions[name]!
            guard ["uzvišen", "vlastiti"].contains(PlanetDignity.classify(planet: name, signIndex: helper.signIndex)) else {
                continue
            }
            for pairName in pair {
                let relation = try analyze(helper, positions[pairName]!, speedConvention: speedConvention,
                                            aspectConvention: aspectConvention)
                if relation.aspect != nil && relation.withinOrb && relation.isApplying {
                    helpers.append(name)
                    break
                }
            }
        }
        return helpers
    }
}
