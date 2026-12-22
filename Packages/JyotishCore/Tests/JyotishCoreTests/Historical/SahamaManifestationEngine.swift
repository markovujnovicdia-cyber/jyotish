import Foundation
@testable import JyotishCore

public enum SahamaRuleStatus: String, Codable, Sendable {
    case satisfied, notSatisfied, insufficientData, notApplicable
    public var label: String {
        switch self {
        case .satisfied: return "Ispunjeno"
        case .notSatisfied: return "Nije ispunjeno"
        case .insufficientData: return "Neodređeno"
        case .notApplicable: return "Nije primjenjivo"
        }
    }
}
public enum SahamaRuleEffect: String, Codable, Sendable {
    case supports, limits, favorable, unfavorable, mixed, cancelsLimitation, information
    public var label: String {
        switch self {
        case .supports: return "Podrška"
        case .limits: return "Ograničenje"
        case .favorable: return "Povoljnost"
        case .unfavorable: return "Nepovoljnost"
        case .mixed: return "Mješovito"
        case .cancelsLimitation: return "Poništenje ograničenja"
        case .information: return "Podatak"
        }
    }
}
public struct SahamaRule: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let priority: Int
    public let source: SahamaSourceReference
    public let verification: SahamaVerification
    /// Sharing an indicator prevents the same observation being counted twice.
    public let criterion: String
    public init(id: String, title: String, priority: Int = 0, source: SahamaSourceReference,
                verification: SahamaVerification = .verified, criterion: String) {
        self.id = id; self.title = title; self.priority = priority; self.source = source
        self.verification = verification; self.criterion = criterion
    }
}
public struct SahamaRuleResult: Codable, Equatable, Sendable, Identifiable {
    public let rule: SahamaRule
    public let status: SahamaRuleStatus
    public let effect: SahamaRuleEffect
    public let facts: [String: String]
    public let overrides: [String]
    public var id: String { rule.id }
}
public enum SahamaManifestationClass: String, Codable, Sendable {
    case stronglySupported, supported, mixed, weaklySupported, limited, unaccented, insufficientData
    public var label: String {
        switch self {
        case .stronglySupported: return "Izrazito podržana"
        case .supported: return "Podržana"
        case .mixed: return "Mješovita"
        case .weaklySupported: return "Slabo podržana"
        case .limited: return "Ograničena tradicionalnim pravilima"
        case .unaccented: return "Bez izražene podrške"
        case .insufficientData: return "Neodređena"
        }
    }
}
public enum SahamaResultQuality: String, Codable, Sendable {
    case favorable, unfavorable, mixed, contextual, neutral
    public var label: String {
        switch self {
        case .favorable: return "Povoljna"
        case .unfavorable: return "Nepovoljna"
        case .mixed: return "Mješovita"
        case .contextual: return "Ovisna o kontekstu"
        case .neutral: return "Bez prevage"
        }
    }
}
public enum SahamaSymbolismNature: String, Codable, Sendable {
    case desirable, undesirable, neutral, contextual
    public var label: String {
        switch self {
        case .desirable: return "Pretežno poželjna"
        case .undesirable: return "Pretežno nepoželjna"
        case .neutral: return "Neutralna"
        case .contextual: return "Ovisna o kontekstu"
        }
    }
}
public struct SahamaIndexConfiguration: Sendable {
    /// These are technical indicator weights, not a classical point system.
    public let weights: [String: Double]
    public let enabled: Bool
    public init(weights: [String: Double] = [:], enabled: Bool = true) {
        self.weights = weights; self.enabled = enabled
    }
    public static let equalCriteria = SahamaIndexConfiguration()
}
public struct SahamaIndexContribution: Codable, Equatable, Sendable, Identifiable {
    public let criterion: String
    public let supporting: Bool
    public let weight: Double
    public let ruleIDs: [String]
    public var id: String { criterion }
}
public struct SahamaManifestationAssessment: Codable, Equatable, Sendable {
    public let annualStrength: SahamaStrengthAssessment
    public let natalStrength: SahamaStrengthAssessment?
    public let rules: [SahamaRuleResult]
    public let classification: SahamaManifestationClass
    public let quality: SahamaResultQuality
    public let symbolism: SahamaSymbolismNature
    public let isComplete: Bool
    public let technicalIndex: Double?
    public let indexContributions: [SahamaIndexContribution]
    public let conflicts: [String]
    public let firstHalfQuality: SahamaResultQuality?
    public let secondHalfQuality: SahamaResultQuality?
    public let unverifiedRules: [String]
    public var overriddenRuleIDs: [String] {
        Array(Set(rules.filter { $0.status == .satisfied && $0.rule.verification.permitsStrictAssessment }
            .flatMap(\.overrides))).sorted()
    }
    public var supportingRuleCount: Int {
        let excluded = Set(overriddenRuleIDs)
        return rules.filter { $0.status == .satisfied && $0.effect == .supports && $0.rule.verification.permitsStrictAssessment && !excluded.contains($0.id) }.count
    }
    public var limitingRuleCount: Int {
        let excluded = Set(overriddenRuleIDs)
        return rules.filter { $0.status == .satisfied && $0.effect == .limits && $0.rule.verification.permitsStrictAssessment && !excluded.contains($0.id) }.count
    }
}

/// Hāyanaratna 4.6 rules are logical predicates, not an additive horoscope score.
/// Unsupported variants and unknown inputs are retained as such in the trace.
public enum SahamaManifestationEngine {
    static let ruinous: Set<Int> = [6, 8, 12]
    private static func source(_ author: String, _ passage: String, _ pages: String) -> SahamaSourceReference {
        SahamaSourceReference(id: "H4.6." + passage, author: author + ", citira Balabhadra",
            chapter: "4.6", passage: passage, pages: pages)
    }
    static func canonical(_ value: String) -> String {
        if let definition = SahamaCatalog.definition(id: value) { return definition.id }
        // Retain spellings accepted by the older assessment API but absent
        // from the catalogue. Catalogue aliases also select the proper rules.
        let aliases = ["Samarthya": "Samarthata", "Manmath": "Manmatha"]
        return aliases[value] ?? value
    }
    public static func symbolism(sahamID: String) -> SahamaSymbolismNature {
        // One classification governs both the catalogue and its assessment.
        // Preserve the API's historical fallback only for non-catalogue IDs.
        guard let definition = SahamaCatalog.definition(id: canonical(sahamID)) else { return .desirable }
        switch definition.symbolism {
        case .desirable: return .desirable
        case .undesirable: return .undesirable
        case .neutral: return .neutral
        case .contextual: return .contextual
        }
    }

    public static func evaluate(
        sahamID: String, longitude: Double, context: SahamaChartContext,
        natalContext: SahamaChartContext? = nil, natalLongitude: Double? = nil,
        aspectConvention: SahamaAspectConvention = .balabhadraTuka,
        indexConfiguration: SahamaIndexConfiguration = .equalCriteria,
        /// A numerical application to a fixed point is not silently promoted
        /// into a classical planetary Ithasala. An independently verified
        /// configuration can be supplied explicitly; nil means unverified.
        verifiedSahamaIthasalaWith: Set<String>? = nil
    ) throws -> SahamaManifestationAssessment {
        let id = canonical(sahamID)
        let strength = try SahamaStrengthEngine.evaluate(longitude: longitude, context: context)
        let aspects = try SahamaAspectEngine.analyze(positions: context.chart.positions,
            targetLongitude: longitude, targetLord: strength.lord, convention: aspectConvention)
        let lordPoint = context.chart.positions[strength.lord]!
        let lordAspects = try SahamaAspectEngine.analyze(positions: context.chart.positions,
            targetLongitude: lordPoint.longitude, targetLord: strength.lord, convention: aspectConvention)
        let contact = aspects.filter { $0.effectiveSignContact }
        let otherLordContacts = lordAspects.filter { $0.effectiveSignContact && $0.planet != strength.lord }
        let own = contact.contains { $0.planet == strength.lord }
        let benefic = contact.contains { $0.planetNature == .benefic }
        let malefic = contact.contains { $0.planetNature == .malefic }
        let beneficConj = contact.contains { $0.planetNature == .benefic && $0.isConjunction }
        let maleficConj = contact.contains { $0.planetNature == .malefic && $0.isConjunction }
        let beneficAspect = contact.contains { $0.planetNature == .benefic && !$0.isConjunction }
        let maleficAspect = contact.contains { $0.planetNature == .malefic && !$0.isConjunction }
        let lordBenefic = otherLordContacts.contains { $0.planetNature == .benefic }
        let lordMalefic = otherLordContacts.contains { $0.planetNature == .malefic }
        let friend = contact.contains {
            ($0.planet != strength.lord) &&
                [2, 4, 8, 10].contains((context.chart.positions[$0.planet]!.signIndex - lordPoint.signIndex + 12) % 12)
        }
        let eighthLord = Astro.signLords[(context.chart.ascendantSign + 7) % 12]
        let eighthConj = contact.contains { $0.planet == eighthLord && $0.isConjunction }
        let maleficIth: Bool? = verifiedSahamaIthasalaWith.map { names in
            names.contains { name in aspects.contains {
                $0.planet == name && $0.planetNature == .malefic && $0.effectiveSignContact
            } }
        }
        var rows: [SahamaRuleResult] = []
        func add(_ key: String, _ title: String, _ condition: Bool?, _ effect: SahamaRuleEffect,
                 _ authority: SahamaSourceReference, _ facts: [String: String],
                 priority: Int = 0, criterion: String? = nil, overrides: [String] = [],
                 verification: SahamaVerification = .verified) {
            let rule = SahamaRule(id: key, title: title, priority: priority, source: authority,
                                 verification: verification, criterion: criterion ?? key)
            rows.append(SahamaRuleResult(rule: rule,
                status: condition.map { $0 ? .satisfied : .notSatisfied } ?? .insufficientData,
                effect: effect, facts: facts, overrides: overrides))
        }
        func yes(_ value: Bool) -> String { value ? "da" : "ne" }
        let baseFacts = ["vladar": strength.lord, "kuća": String(strength.house),
                         "kuća vladara": String(strength.lordHouse)]
        add("Samarasimha.LordStrength", "Dostojanstvo vladara i aspekt lagne",
            strength.conclusion == .strong,
            .supports, SahamaStrengthEngine.authority,
            ["dostojanstva": strength.dignities.joined(separator: ", "), "aspekt lagne": yes(strength.aspectsAscendant)],
            criterion: "lordStrength")
        add("Romaka.SahamaStrength", "Kontakt vladara i benefika ili snažan vladar",
            (own && benefic) || strength.conclusion == .strong, .supports,
            source("Romaka", "Snaga sahame", "395"),
            ["vladar kontaktira sahamu": yes(own), "benefički kontakt": yes(benefic), "snaga vladara": strength.conclusion.label],
            criterion: own && benefic ? "pointSupport" : "lordStrength")
        // The same primary sentence explicitly defines weakness as the
        // opposite (H4.6 p395). The negative branch was previously omitted.
        // Share the strength criterion so it cannot add a second numeric vote.
        add("Romaka.SahamaWeakness", "Izostanak kontakta vladara i benefika te snažnog vladara",
            !((own && benefic) || strength.conclusion == .strong), .limits,
            source("Romaka", "Slabost sahame: suprotno uvjetima snage", "395"),
            ["vladar kontaktira sahamu": yes(own), "benefički kontakt": yes(benefic),
             "snaga vladara": strength.conclusion.label], criterion: "lordStrength")
        let visibility = strength.heliacallyRisen
        let yadava: Bool? = !(own || friend || benefic) ? false : visibility
        add("Yadava.SupportAndVisibility", "Podrška sahami i heliakalno izišli vladar", yadava, .supports,
            source("Yādava", "Tājikayogasudhānidhi 11.32", "397"),
            ["kontakt vladara, prijatelja ili benefika": yes(own || friend || benefic),
             "heliakalna vidljivost": visibility.map(yes) ?? "nepoznata"], criterion: "pointSupport")
        add("Romaka.RuinousLord", "Vladar sahame u šestoj, osmoj ili dvanaestoj kući",
            ruinous.contains(strength.lordHouse), .unfavorable,
            source("Romaka", "Vladar u nepovoljnoj kući i poništenje", "395"), baseFacts,
            criterion: "lordHouse")
        add("Romaka.BeneficCancellation", "Benefički kontakt poništava nepovoljnost položaja vladara",
            ruinous.contains(strength.lordHouse) && benefic, .cancelsLimitation,
            source("Romaka", "Vladar u nepovoljnoj kući i poništenje", "395"),
            ["nepovoljna kuća vladara": yes(ruinous.contains(strength.lordHouse)), "benefički kontakt": yes(benefic)],
            priority: 10, criterion: "lordHouse", overrides: ["Romaka.RuinousLord"])
        // False AND unknown is false; unknown is never coerced to true.
        let block = eighthConj ? maleficIth : false
        add("Romaka.EighthAndMaleficIthasala", "Konjunkcija vladara osme kuće i malefička Ithasala",
            block, .limits, source("Romaka", "Složeno ograničenje rezultata", "395"),
            ["konjunkcija vladara osme": yes(eighthConj),
             "verificirana malefička Ithasala": maleficIth.map(yes) ?? "nepotvrđena"],
            priority: 20, criterion: "eighthIthasala")
        let rulerOccupation = [context.yearLord, context.ascendantLord].compactMap { $0 }.contains { name in
                guard let p = context.chart.positions[name] else { return false }
                return abs(Astro.signedDifference(p.longitude - longitude)) <= 1e-9
            }
        add("Samarasimha.YearLordOccupation", "Vladar godine ili lagne na egzaktnoj longitudi sahame",
            rulerOccupation ? true : (context.yearLord == nil ? nil : false), .supports,
            source("Samarasiṃha", "Tājikaśāstra: položaj vladara godine ili lagne", "399"),
            ["vladar godine": context.yearLord ?? "nepoznat", "vladar lagne": context.ascendantLord,
             "longituda": String(longitude)], priority: 10, criterion: "rulerOccupation")
        add("Nilakantha.BurntLord", "Spaljeni vladar sahame", strength.isCombust, .unfavorable,
            source("Nīlakaṇṭha", "Saṃjñātantra 3.35–36", "399"),
            ["vladar": strength.lord, "udaljenost od Sunca": String(strength.solarSeparation),
             "verificirana granica spaljenosti": "nije dostupna"], criterion: "combustion")

        var natal: SahamaStrengthAssessment?
        var natalBlocked = false
        var natalKnown = false
        if let birth = natalContext, let birthLongitude = natalLongitude {
            let n = try SahamaStrengthEngine.evaluate(longitude: birthLongitude, context: birth)
            natal = n
            let birthAspects = try SahamaAspectEngine.analyze(positions: birth.chart.positions,
                targetLongitude: birthLongitude, targetLord: n.lord, convention: aspectConvention)
            let nc = birthAspects.filter { $0.effectiveSignContact }
            let ownBirth = nc.contains { $0.planet == n.lord }
            let beneficBirth = nc.contains { $0.planetNature == .benefic }
            let nl = birth.chart.positions[n.lord]!
            let friendBirth = nc.contains {
                [2, 4, 8, 10].contains((birth.chart.positions[$0.planet]!.signIndex - nl.signIndex + 12) % 12)
            }
            natalBlocked = n.conclusion == .weak && !ownBirth && !beneficBirth && !friendBirth
            natalKnown = true
            add("Nilakantha.NatalGate", "Natalni potencijal prema provjerenim kriterijima", natalKnown ? natalBlocked : nil, .limits,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.30; Balabhadrin komentar", "397"),
                ["natalna snaga vladara": n.conclusion.label, "kontakt vladara": yes(ownBirth),
                 "benefički kontakt": yes(beneficBirth), "prijateljski kontakt": yes(friendBirth)],
                priority: 30, criterion: "natalGate")
            add("Nilakantha.NatalHouseAnnualAffliction", "Nepovoljna natalna kuća i godišnji malefički utjecaj",
                ruinous.contains(n.house) && malefic, .unfavorable,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.35–36", "399"),
                ["natalna kuća": String(n.house), "godišnji malefički kontakt": yes(malefic)], criterion: "natalHouse")
        } else {
            add("Nilakantha.NatalGate", "Natalni potencijal prema provjerenim kriterijima", nil, .limits,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.30", "397"), ["natalna analiza": "nije dostupna"],
                priority: 30, criterion: "natalGate")
        }

        var firstHalf: SahamaResultQuality?
        var secondHalf: SahamaResultQuality?
        if maleficConj && beneficAspect { firstHalf = .unfavorable; secondHalf = .favorable }
        if beneficConj && maleficAspect {
            if firstHalf != nil { firstHalf = .mixed; secondHalf = .mixed }
            else { firstHalf = .favorable; secondHalf = .unfavorable }
        }
        add("Nilakantha.HalfYearAdverseThenGood", "Malefička konjunkcija i benefički aspekt: dvije polovice godine",
            maleficConj && beneficAspect, .mixed,
            source("Nīlakaṇṭha", "Saṃjñātantra 3.33; Balabhadrine polovice godine", "397"),
            ["malefička konjunkcija": yes(maleficConj), "benefički aspekt": yes(beneficAspect)], criterion: "halfYear")
        add("Nilakantha.HalfYearGoodThenAdverse", "Benefička konjunkcija i malefički aspekt: dvije polovice godine",
            beneficConj && maleficAspect, .mixed,
            source("Nīlakaṇṭha", "Saṃjñātantra 3.33; Balabhadrine polovice godine", "397"),
            ["benefička konjunkcija": yes(beneficConj), "malefički aspekt": yes(maleficAspect)], criterion: "halfYear")

        // Each entry below points to that sahama's own passage. This is not a
        // blanket extension of the fortune formula to all requested names.
        let ownAndBenefic: [String: String] = [
            "Vidya":"401", "Mahatmya":"403", "Gaurava":"403",
            "Jala":"407", "Karma":"407", "Manmatha":"409", "Kshama":"409",
            "Shastra":"409", "Bandaka":"409", "Paradesa":"409", "Artha":"409",
            "Anyadara":"411", "Anyakarma":"411", "Vanij":"411", "Karyasiddhi":"411",
            "Prasuti":"411", "Shraddha":"413", "Preeti":"413", "Bala":"413",
            "Vyapara":"413", "Upaya":"415", "Guruta":"415", "Jalapatha":"415",
            "Bharya":"415", "Gaja":"415", "Ashva":"415", "Ushtra":"415",
            "Chatushpada":"415", "Sanmati":"415", "Pitrivya":"417", "Akhetaka":"417"
        ]
        let eitherOwnOrBenefic: [String: String] = ["Guru":"401", "Mitra":"403", "Samarthata":"403",
                                                  "Bhratri":"403", "Bhritya":"415"]
        if let pages = ownAndBenefic[id] {
            add("Specific.\(id).OwnerAndBenefic", "\(id): kontakt vlastitog vladara i benefika",
                own && benefic, .supports, source("Balabhadra, kompilacija", "Posebno pravilo za \(id)", pages),
                ["kontakt vladara": yes(own), "benefički kontakt": yes(benefic)],
                priority: 10, criterion: "pointSupport")
        }
        if let pages = eitherOwnOrBenefic[id] {
            add("Specific.\(id).OwnerOrBenefic", "\(id): kontakt vladara ili benefika",
                own || benefic, .supports, source("Balabhadra, kompilacija", "Posebno pravilo za \(id)", pages),
                ["kontakt vladara": yes(own), "benefički kontakt": yes(benefic)],
                priority: 10, criterion: "pointSupport")
        }
        if id == "Rajya" {
            add("Specific.Rajya.SahamaAndLordSupport", "Rajya: benefička podrška sahami i njezinu vladaru",
                own && benefic && lordBenefic, .supports,
                source("Balabhadra, kompilacija", "Posebno pravilo za Rājya", "405"),
                ["kontakt vladara": yes(own), "benefički kontakt sahame": yes(benefic),
                 "benefički kontakt vladara": yes(lordBenefic)], priority: 10, criterion: "pointSupport")
        }
        if id == "Punya" {
            add("Specific.Punya.StrongAndSupported", "Punya: snaga i podrška vladara ili benefika",
                strength.conclusion == .strong && (own || benefic), .supports,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.31, 34", "401"), baseFacts,
                priority: 10, criterion: "pointSupport")
            add("Specific.Punya.BadHouse", "Punya u šestoj, osmoj ili dvanaestoj kući",
                ruinous.contains(strength.house), .unfavorable,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.32", "397"), baseFacts,
                priority: 10, criterion: "pointHouse")
            add("Specific.Punya.LateCancellation", "Punya: završna podrška vladara ili benefika",
                ruinous.contains(strength.house) && (own || beneficAspect), .cancelsLimitation,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.32", "397"), baseFacts,
                priority: 20, criterion: "pointHouse", overrides: ["Specific.Punya.BadHouse"])
        }
        if id == "Asha" {
            add("Specific.Asha.SupportOutsideBadHouses", "Asha: benefička podrška izvan nepovoljnih kuća",
                benefic && !ruinous.contains(strength.house), .supports,
                source("Balabhadra, kompilacija", "Posebno pravilo za Āśā", "403"), baseFacts,
                priority: 10, criterion: "pointSupport")
            add("Specific.Asha.AfflictedLord", "Asha: malefički kontakt vladara", lordMalefic, .unfavorable,
                source("Balabhadra, kompilacija", "Posebno pravilo za Āśā", "403"), baseFacts, priority: 10, criterion: "lordAffliction")
        }
        if id == "Yashas" {
            add("Specific.Yashas.EighthAndAfflicted", "Yashas: vladar u osmoj kući pod malefičkim utjecajem",
                strength.lordHouse == 8 && lordMalefic, .unfavorable,
                source("Romaka", "Posebno pravilo za Yaśas", "401"), baseFacts,
                priority: 10, criterion: "lordAffliction")
            add("Specific.Yashas.BeneficLord", "Yashas: benefička konjunkcija vladara",
                otherLordContacts.contains { $0.planetNature == .benefic && $0.isConjunction }, .favorable,
                source("Romaka", "Posebno pravilo za Yaśas", "401"), baseFacts, priority: 10, criterion: "lordSupport")
        }
        if id == "Karma" {
            add("Specific.Karma.LordBeneficWithoutMalefic", "Karma: snažan vladar s benefičkim aspektom bez malefičke konjunkcije",
                strength.conclusion == .strong && lordBenefic && !otherLordContacts.contains { $0.planetNature == .malefic && $0.isConjunction },
                .favorable, source("Balabhadra, kompilacija", "Posebno pravilo za Karman", "407"), baseFacts,
                priority: 10, criterion: "lordSupport")
            add("Specific.Karma.RetrogradeLord", "Karma: retrogradni vladar", strength.isRetrograde, .unfavorable,
                source("Balabhadra, kompilacija", "Posebno pravilo za Karman", "407"), baseFacts,
                priority: 10, criterion: "lordMotion")
        }
        if id == "Roga" {
            let lordNature = aspects.first { $0.planet == strength.lord }?.planetNature
            add("Specific.Roga.MaleficLordAndContacts", "Roga: malefički vladar pod malefičkim utjecajem",
                lordNature == .malefic && lordMalefic, .supports,
                source("Balabhadra, kompilacija", "Posebno pravilo za Māndya", "407"), baseFacts,
                priority: 10, criterion: "specificRoga")
            add("Specific.Roga.BeneficLordAndContacts", "Roga: benefički vladar pod benefičkim utjecajem",
                lordNature == .benefic && lordBenefic, .limits,
                source("Balabhadra, kompilacija", "Posebno pravilo za Māndya", "407"), baseFacts,
                priority: 20, criterion: "specificRoga")
        }
        if id == "Bandhana" {
            add("Specific.Bandhana.OwnerContact", "Bandhana: vlastiti vladar ograničava simboliku", own, .limits,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.51", "415"), baseFacts, priority: 20, criterion: "specificBandhana",
                overrides: ["Samarasimha.LordStrength", "Romaka.SahamaStrength", "Yadava.SupportAndVisibility", "Samarasimha.YearLordOccupation"])
            add("Specific.Bandhana.MaleficContact", "Bandhana: malefički kontakt", malefic, .supports,
                source("Nīlakaṇṭha", "Saṃjñātantra 3.51", "415"), baseFacts, priority: 10, criterion: "specificBandhana")
        }
        if id == "Daridra" || id == "Ripu" {
            add("Specific.\(id).MaleficLimitsSymbolism", "\(id): malefički kontakt ograničava simboliku",
                id == "Ripu" ? maleficConj : malefic, .limits,
                source("Balabhadra, kompilacija", "Posebno pravilo za \(id)", id == "Ripu" ? "413" : "415"), baseFacts,
                priority: 20, criterion: "specific\(id)",
                overrides: ["Samarasimha.LordStrength", "Romaka.SahamaStrength", "Yadava.SupportAndVisibility", "Samarasimha.YearLordOccupation"])
        }
        if id == "Jadya" {
            add("Specific.Jadya.BeneficConjunction", "Jadya: benefička konjunkcija podupire simboliku", beneficConj, .supports,
                source("Balabhadra, kompilacija", "Posebno pravilo za Jāḍya", "413"), baseFacts, priority: 10, criterion: "specificJadya")
            add("Specific.Jadya.OwnerAndMalefic", "Jadya: kontakt vladara i malefika daje povoljnost", own && malefic, .favorable,
                source("Balabhadra, kompilacija", "Posebno pravilo za Jāḍya", "413"), baseFacts, priority: 10, criterion: "specificJadyaQuality")
        }
        if id == "Vyasana" || id == "Paniyapatana" {
            add("Specific.\(id).MaleficContact", "\(id): malefički kontakt podupire simboliku",
                id == "Paniyapatana" ? maleficConj : malefic, .supports,
                source("Balabhadra, kompilacija", "Posebno pravilo za \(id)", id == "Vyasana" ? "415" : "413"), baseFacts,
                priority: 10, criterion: "specific\(id)")
        }
        if id == "Santapa" {
            add("Specific.Santapa.OwnerAndBenefic", "Santapa: kontakt vladara i benefika podupire simboliku",
                own && benefic, .supports,
                source("Balabhadra, kompilacija", "Posebno pravilo za Saṃtāpa; kritička bilješka 77", "413"), baseFacts,
                priority: 10, criterion: "pointSupport")
            add("Specific.Santapa.AdverseQuality", "Santapa: obje opisane alternative imaju nepovoljnu kvalitetu",
                true, .unfavorable,
                source("Balabhadra, kompilacija", "Kritička bilješka 77", "413"), [:], priority: 10, criterion: "specificQuality")
        }

        let canceled = Set(rows.filter { $0.status == .satisfied && $0.rule.verification.permitsStrictAssessment }
            .flatMap(\.overrides))
        let active = rows.filter { $0.status == .satisfied && $0.rule.verification.permitsStrictAssessment && !canceled.contains($0.id) }
        let supporting = active.filter { $0.effect == .supports }
        let limiting = active.filter { $0.effect == .limits }
        var conflicts: [String] = []
        if !supporting.isEmpty && !limiting.isEmpty { conflicts.append("Istodobna podrška i ograničenje manifestacije.") }
        let jadyaQualityConflict = id == "Jadya" && beneficConj && own && malefic
        if jadyaQualityConflict { conflicts.append("Jāḍya: istodobno su ispunjena posebna pravila suprotne kvalitete.") }
        let classification: SahamaManifestationClass
        if natalBlocked || block == true { classification = .limited }
        else if !natalKnown { classification = .insufficientData }
        else if !supporting.isEmpty && !limiting.isEmpty { classification = .mixed }
        else if !limiting.isEmpty { classification = .weaklySupported }
        else if active.contains(where: { $0.id == "Samarasimha.YearLordOccupation" }) { classification = .stronglySupported }
        else if !supporting.isEmpty { classification = .supported }
        // A complete natal chart with no active support or limitation is an
        // evaluated absence of emphasis, not missing natal data. Unknown
        // ancillary predicates remain unknown in the rule trace.
        else { classification = .unaccented }
        let nature = symbolism(sahamID: id)
        let directGood = active.contains { $0.effect == .favorable }
        let directBad = active.contains { $0.effect == .unfavorable }
        let quality: SahamaResultQuality
        // Both Saṃtāpa alternatives are adverse in the primary passage and
        // its critical note 77 (p413), so no invented favorable branch is used.
        if id == "Santapa" { quality = .unfavorable }
        else if (directGood && directBad) || firstHalf != nil || jadyaQualityConflict { quality = .mixed }
        else if directGood { quality = .favorable }
        else if directBad { quality = .unfavorable }
        else if !supporting.isEmpty && !limiting.isEmpty {
            quality = nature == .desirable || nature == .undesirable ? .mixed : .contextual
        }
        else if !supporting.isEmpty {
            quality = nature == .undesirable ? .unfavorable : (nature == .desirable ? .favorable : .contextual)
        } else if !limiting.isEmpty {
            switch nature {
            case .undesirable: quality = .favorable
            // Weak support for a desirable matter does not itself assert a
            // separate adverse event (or undo an explicit cancellation).
            case .desirable: quality = .neutral
            case .neutral, .contextual: quality = .contextual
            }
        // This is a computed lack of active quality indicators; it does not
        // claim that missing heliacal observations were evaluated as false.
        } else { quality = .neutral }
        var contributions: [SahamaIndexContribution] = []
        // The equal-indicator index is expressly technical. Duplicate rules
        // using the same evidence share one contribution; opposite outcomes
        // for the same indicator stay a conflict and receive no numeric vote.
        let signals = rows.filter {
            $0.rule.verification.permitsStrictAssessment && !canceled.contains($0.id)
                && ($0.effect == .supports || ($0.effect == .limits && $0.status == .satisfied))
        }
        for key in Set(signals.map { $0.rule.criterion }).sorted() {
            let rs = signals.filter { $0.rule.criterion == key }
            let satisfied = rs.filter { $0.status == .satisfied }
            let effects = Set(satisfied.map { $0.effect.rawValue })
            guard effects.count == 1 else {
                if effects.count > 1 {
                    conflicts.append("Suprotni doprinosi kriterija \(key); isključeno iz tehničkog indeksa.")
                    continue
                }
                // A failed positive criterion contributes zero only when all
                // its alternative predicates are known. Unknown is omitted.
                if rs.contains(where: { $0.status != .notSatisfied }) { continue }
                let weight = indexConfiguration.weights[key] ?? 1
                guard weight.isFinite, weight > 0 else { continue }
                contributions.append(SahamaIndexContribution(criterion: key,
                    supporting: false, weight: weight, ruleIDs: rs.map(\.id)))
                continue
            }
            let weight = indexConfiguration.weights[key] ?? 1
            guard weight.isFinite, weight > 0 else { continue }
            contributions.append(SahamaIndexContribution(criterion: key,
                supporting: satisfied[0].effect == .supports, weight: weight, ruleIDs: rs.map(\.id)))
        }
        let denominator = contributions.reduce(0) { $0 + $1.weight }
        let numerator = contributions.filter(\.supporting).reduce(0) { $0 + $1.weight }
        let index = indexConfiguration.enabled && denominator > 0 ? 100 * numerator / denominator : nil
        return SahamaManifestationAssessment(
            annualStrength: strength, natalStrength: natal, rules: rows,
            classification: classification, quality: quality, symbolism: nature,
            isComplete: natalKnown && !rows.contains { $0.status == .insufficientData },
            technicalIndex: index, indexContributions: contributions, conflicts: conflicts,
            firstHalfQuality: firstHalf, secondHalfQuality: secondHalf,
            unverifiedRules: ["Heliakalna vidljivost i granica spaljenosti zahtijevaju verificirane podatke.",
                "Matematička aplikacija prema fiksnoj točki nije sama po sebi planetarna Ithasala."])
    }
}
