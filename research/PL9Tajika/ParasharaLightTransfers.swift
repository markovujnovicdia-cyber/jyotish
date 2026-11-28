// RESEARCH ONLY: excluded from both the app and JyotishCore targets.
import Foundation
@testable import JyotishCore

extension ParasharaLightTajika {
    /// Translation/collection of light is a three-planet condition. The
    /// 2026 supplied PDF's four pairs suggested two mediator legs rather than
    /// the endpoint pair. This graph interpretation is only a hypothesis:
    /// the additional 2025/2027 primary reports contradict this candidate's
    /// presence rules. No such reinterpretation enters the runtime report.
    ///
    /// The pinned secondary comparison suppresses these two names despite
    /// publishing their mathematical rules. That suppression contradicts the
    /// user's positive Nakata printout and is deliberately not adopted here.
    static func transferFormations(positions: [String: PlanetPosition]) -> [String: [TajikaYogaFormation]] {
        let names = Tajika.planets
        let ranks = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($0.element, $0.offset) })
        func hasAspect(_ a: String, _ b: String) -> Bool {
            Tajika.aspect(signA: positions[a]!.signIndex, signB: positions[b]!.signIndex) != nil
        }
        func inOrb(_ a: String, _ b: String) -> Bool {
            abs(positions[a]!.degree - positions[b]!.degree) < (Tajika.deeptamsha[a]! + Tajika.deeptamsha[b]!) / 2
        }
        func applying(_ faster: String, _ slower: String) -> Bool {
            ranks[faster]! < ranks[slower]! && !positions[faster]!.isRetrograde
                && hasAspect(faster, slower) && inOrb(faster, slower)
                && positions[faster]!.degree < positions[slower]!.degree
        }
        func separating(_ faster: String, _ slower: String) -> Bool {
            ranks[faster]! < ranks[slower]! && hasAspect(faster, slower) && inOrb(faster, slower)
                && positions[faster]!.degree > positions[slower]!.degree
        }
        var result: [String: [TajikaYogaFormation]] = ["Nakta": [], "Yamaya": []]
        for (index, first) in names.enumerated() where first != "Jupiter" {
            for second in names.dropFirst(index + 1) {
                // Merely sharing a sign/aspect does not connect a pair beyond
                // its orb. Conversely, an exact contact cannot be a transfer.
                guard !(hasAspect(first, second) && inOrb(first, second)) else { continue }
                var translating: [String] = [], collecting: [String] = []
                for helper in names where helper != first && helper != second {
                    if ranks[helper]! < ranks[first]! && ranks[helper]! < ranks[second]!,
                       (separating(helper, first) && applying(helper, second))
                        || (separating(helper, second) && applying(helper, first)) {
                        translating.append(helper)
                    }
                    if ranks[helper]! > ranks[first]! && ranks[helper]! > ranks[second]!,
                       applying(first, helper) && applying(second, helper) {
                        collecting.append(helper)
                    }
                }
                for (name, helpers) in [("Nakta", translating), ("Yamaya", collecting)] where !helpers.isEmpty {
                    result[name, default: []].append(TajikaYogaFormation(
                        pair: [first, second], helpers: helpers, participants: [first, second] + helpers
                    ))
                }
            }
        }
        return result
    }
}
