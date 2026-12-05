import Foundation

/// A planetary configuration involving the Sahama's ruler. A Sahama itself is
/// never inserted into a planetary yoga as though it were a moving planet.
public struct SahamaYogaAssessment: Codable, Equatable, Sendable, Identifiable {
    public let name: String
    public let counterpart: String?
    public let roles: [String]
    /// nil means that the complete condition has not been determined. In
    /// particular, failure of a sufficient positive test is not a negative.
    public let found: Bool?
    public let verification: SahamaVerification
    public let participants: [String]
    public let helpers: [String]
    public let sourceReferences: [SahamaSourceReference]
    public let note: String?
    public var id: String { name + "/" + (counterpart ?? "chart") }
    public var isConfirmedActive: Bool { found == true && verification == .verified }
}

public enum SahamaYogaEngine {
    public static let names = [
        "Ishkavala", "Induvara", "Ithasala", "Isarapha", "Nakta", "Yamaya",
        "Manau", "Kambula", "Gairi-Kambula", "Khallasara", "Radda",
        "Duparikutha", "Duttota", "Tambira", "Kutta", "Durupha"
    ]

    /// Classical source definitions are distinct from the original app's PL9
    /// compatibility model. The latter is forwarded unchanged and is not
    /// represented as classical proof. All sixteen families remain observable,
    /// including unresolved families with a nil rather than false result.
    public static func evaluate(
        context: SahamaChartContext, sahamaLord: String,
        relevantHouse: Int? = nil, method: SahamaMethod = .balabhadra
    ) -> [SahamaYogaAssessment] {
        let positions = context.chart.positions
        guard Tajika.planets.contains(sahamaLord),
              context.chart.ascendantLongitude.isFinite,
              Tajika.planets.allSatisfy({ name in
                  guard let point = positions[name] else { return false }
                  return point.name == name && point.longitude.isFinite && point.speed.isFinite
              }) else {
            return names.map { make($0, lord: sahamaLord, found: nil,
                                    note: "Nedostaju valjani planetarni podaci.") }
        }
        if method == .compatibility {
            return compatibility(context: context, lord: sahamaLord, relevantHouse: relevantHouse)
        }

        let houses = Dictionary(uniqueKeysWithValues: Tajika.planets.map { name in
            (name, Astro.house(sign: positions[name]!.signIndex,
                              ascendantSign: context.chart.ascendantSign))
        })
        var result: [SahamaYogaAssessment] = [
            make("Ishkavala", lord: sahamaLord,
                 found: houses.values.allSatisfy { ![3, 6, 9, 12].contains($0) },
                 participants: Tajika.planets, verification: .verified),
            make("Induvara", lord: sahamaLord,
                 found: houses.values.allSatisfy { [3, 6, 9, 12].contains($0) },
                 participants: Tajika.planets, verification: .verified)
        ]
        let principal = positions[sahamaLord]!
        for otherName in Tajika.planets where otherName != sahamaLord {
            let other = positions[otherName]!
            let pair = [sahamaLord, otherName]
            let roles = roles(for: otherName, context: context, relevantHouse: relevantHouse)
            let relation = currentRelation(principal, other)
            let applying = relation.ithasala == true
            for name in names.dropFirst(2) where !["Kutta", "Durupha"].contains(name) {
                var found: Bool?
                var helpers: [String] = []
                var verification: SahamaVerification = .verified
                var note: String? = ownOrbPolicy
                switch name {
                case "Ithasala":
                    // This is a sufficient present/perfected condition. The
                    // source's future applications require a separate forecast.
                    found = applying ? true : nil
                    if !applying { note = "Tekuća/dovršena veza nije potvrđena; buduća varijanta nije određena. " + ownOrbPolicy }
                case "Isarapha":
                    found = relation.isarapha
                case "Nakta", "Yamaya":
                    let transfer = transferHelpers(principal, other, positions: positions,
                                                   collecting: name == "Yamaya")
                    helpers = transfer.helpers
                    found = transfer.found
                    note = name == "Yamaya"
                        ? "Indijski primjer: sporiji posrednik između stupnjeva; ne zahtijeva dvije primjene. Orbis posrednika."
                        : "Posrednik brži od oba; dopušten jednak krajnji stupanj. " + ownOrbPolicy
                case "Manau":
                    if applying, let fast = relation.faster {
                        helpers = ["Mars", "Saturn"].filter { name in
                            guard name != fast.name else { return false }
                            let point = positions[name]!
                            let separation = (fast.signIndex - point.signIndex + 12) % 12
                            return [0, 3, 6, 9].contains(separation)
                                && abs(point.degree - fast.degree) <= Tajika.deeptamsha[name]!
                        }
                        if !helpers.isEmpty { found = true }
                    }
                    note = "Dokazan dovoljan uvjet: glavna Ithasala i neprijateljski kontakt Marsa/Saturna unutar njegova orbisa."
                case "Kambula":
                    if applying, !pair.contains("Mjesec"),
                       currentRelation(positions["Mjesec"]!, principal).ithasala == true,
                       currentRelation(positions["Mjesec"]!, other).ithasala == true {
                        found = true; helpers = ["Mjesec"]
                    }
                    note = "Strukturni uvjet s Mjesečevom vezom prema obama planetima; ne određuje šesnaest kvalitativnih podvrsta."
                case "Radda":
                    let weak = pair.filter { name in
                        positions[name]!.isRetrograde || [6, 8, 12].contains(houses[name]!)
                            || context.heliacalVisibility[name] == false
                    }
                    if applying && !weak.isEmpty { found = true; helpers = weak }
                    note = "Dokazan dovoljan uvjet: Ithasala i retrogradnost, kuća 6/8/12 ili potvrđen helijakalni zalazak. Ostali uvjeti nisu proglašeni odsutnima."
                case "Duttota":
                    if applying, isFallen(principal), isFallen(other) {
                        helpers = Tajika.planets.filter { name in
                            guard !pair.contains(name) else { return false }
                            let helper = positions[name]!
                            return ownOrExalted(helper)
                                && (currentRelation(principal, helper).ithasala == true
                                    || currentRelation(other, helper).ithasala == true)
                        }
                        if !helpers.isEmpty { found = true }
                    }
                    note = "Dokazan dovoljan primjer: oba glavna planeta u padu i pomoć planeta u vlastitom znaku/egzaltaciji kroz Ithasalu. Šire dostojanstvene varijante nisu isključene."
                case "Khallasara":
                    // Balabhadra explicitly argues for a pre-existing L/K
                    // Ithasala. His cited Jirnatajika contradicts him (fn45).
                    if applying, !pair.contains("Mjesec") {
                        let moon = positions["Mjesec"]!
                        if !signAspect(moon, principal) && !signAspect(moon, other) { found = true }
                    }
                    verification = .documentedVariant
                    note = "Balabhadrin izbor: postojeća glavna Ithasala i Mjesec bez veze s obama planetima; spor u izvoru, bilješka 45."
                case "Gairi-Kambula":
                    verification = .unverified
                    note = "Buduća Mjesečeva promjena znaka i dostojanstvo primatelja zahtijevaju potvrđenu vremensku provjeru; problem izvornog primjera, bilješka 41."
                case "Duparikutha":
                    verification = .unverified
                    note = "Potrebna je cjelovita potvrda odsutnosti dostojanstava bržeg i dostojanstva sporijeg, uključujući triplicitet; numerički PVB prag nije zamjena."
                case "Tambira":
                    verification = .unverified
                    note = "Snaga i buduća veza preko granice znaka nisu određene; problem izvornog primjera, bilješka 48."
                default:
                    verification = .unverified
                }
                result.append(make(name, lord: sahamaLord, counterpart: otherName,
                                   roles: roles, found: found, helpers: helpers,
                                   participants: pair, verification: verification, note: note))
            }
        }
        result.append(make("Kutta", lord: sahamaLord, found: nil,
                           verification: .unverified,
                           note: "Za cjelovitu konjunkciju uvjeta potrebni su potvrđena helijakalna vidljivost, snaga vremena, dostojanstva i svi benefički/malefički kontakti."))
        let weakLord = principal.isRetrograde || [6, 8, 12].contains(houses[sahamaLord]!)
            || context.heliacalVisibility[sahamaLord] == false
        result.append(make("Durupha", lord: sahamaLord, found: weakLord ? true : nil,
                           verification: .verified,
                           note: "Dovoljan pojedinačan uvjet slabosti: retrogradnost, kuća 6/8/12 ili potvrđen helijakalni zalazak. Ostali i posebni Mjesečevi uvjeti ostaju zasebni."))
        return result
    }

    private static let ownOrbPolicy = "Konzervativna računalna politika: kontakt unutar oba vlastita orbisa; nije tvrdnja o jedinoj klasičnoj kombinaciji orbisa."

    private struct CurrentRelation {
        let ithasala: Bool?
        let isarapha: Bool?
        let faster: PlanetPosition?
    }

    /// The prose's present subtype and the ancient commentator's <1°
    /// postperfection subtype. No arbitrary days or one-degree perfection
    /// tolerance are introduced. Numerical equality tolerance is machine-scale.
    private static func currentRelation(_ a: PlanetPosition, _ b: PlanetPosition) -> CurrentRelation {
        let velocityGap = abs(a.speed) - abs(b.speed)
        guard abs(velocityGap) > 1e-12 else {
            return CurrentRelation(ithasala: nil, isarapha: nil, faster: nil)
        }
        let fast = velocityGap > 0 ? a : b
        let slow = velocityGap > 0 ? b : a
        guard contact(a, b) == true else {
            return CurrentRelation(ithasala: nil, isarapha: contact(a, b) == false ? false : nil, faster: fast)
        }
        let gap = slow.degree - fast.degree
        let completed = abs(gap) <= 1e-10
        let approaching = gap > 0 && fast.speed > 0 && fast.speed > slow.speed
        let justPast = gap < 0 && gap > -1 && fast.speed > 0
        let separating = -gap >= 1 && fast.speed > 0 && fast.speed > slow.speed
        return CurrentRelation(ithasala: (completed || approaching || justPast) ? true : nil,
                               isarapha: separating, faster: fast)
    }

    private static func signAspect(_ a: PlanetPosition, _ b: PlanetPosition) -> Bool {
        Tajika.aspect(signA: a.signIndex, signB: b.signIndex) != nil
    }

    /// A contact outside both own orbs is demonstrably absent. Between the two
    /// orb limits the sources do not uniquely settle the combination policy.
    private static func contact(_ a: PlanetPosition, _ b: PlanetPosition) -> Bool? {
        guard signAspect(a, b) else { return false }
        let gap = abs(a.degree - b.degree)
        let orbA = Tajika.deeptamsha[a.name]!, orbB = Tajika.deeptamsha[b.name]!
        if gap <= min(orbA, orbB) { return true }
        if gap > max(orbA, orbB) { return false }
        return nil
    }

    private static func transferHelpers(_ a: PlanetPosition, _ b: PlanetPosition,
                                        positions: [String: PlanetPosition], collecting: Bool)
        -> (helpers: [String], found: Bool?) {
        let direct = contact(a, b)
        guard direct == false else { return ([], direct == true ? false : nil) }
        var helpers: [String] = []
        var undecided = false
        for name in Tajika.planets where name != a.name && name != b.name {
            let helper = positions[name]!
            guard helper.degree >= min(a.degree, b.degree),
                  helper.degree <= max(a.degree, b.degree) else { continue }
            if collecting {
                guard abs(helper.speed) < min(abs(a.speed), abs(b.speed)),
                      signAspect(helper, a), signAspect(helper, b),
                      abs(helper.degree - a.degree) <= Tajika.deeptamsha[name]!,
                      abs(helper.degree - b.degree) <= Tajika.deeptamsha[name]! else { continue }
                helpers.append(name)
            } else {
                guard abs(helper.speed) > max(abs(a.speed), abs(b.speed)) else { continue }
                // A direct helper carries the example's separating then
                // applying light. A retrograde helper is not silently treated
                // as the same configuration.
                guard helper.speed > 0 else { undecided = true; continue }
                let first = contact(helper, a), second = contact(helper, b)
                if first == true && second == true { helpers.append(name) }
                else if first == nil || second == nil { undecided = true }
            }
        }
        return (helpers, helpers.isEmpty ? (undecided ? nil : false) : true)
    }

    private static func ownOrExalted(_ point: PlanetPosition) -> Bool {
        Astro.signLords[point.signIndex] == point.name
            || PlanetDignity.exaltation[point.name]?.0 == point.signIndex
    }
    private static func isFallen(_ point: PlanetPosition) -> Bool {
        guard let exalted = PlanetDignity.exaltation[point.name]?.0 else { return false }
        return point.signIndex == (exalted + 6) % 12
    }

    private static func roles(for planet: String, context: SahamaChartContext,
                              relevantHouse: Int?) -> [String] {
        var values: [String] = []
        if planet == context.ascendantLord { values.append("Vladar lagne") }
        if planet == context.yearLord { values.append("Vladar godine") }
        if planet == context.munthaLord { values.append("Vladar Munthe") }
        let eighth = Astro.signLords[(context.chart.ascendantSign + 7) % 12]
        if planet == eighth { values.append("Vladar osme kuće") }
        if let number = relevantHouse, (1...12).contains(number),
           planet == Astro.signLords[(context.chart.ascendantSign + number - 1) % 12] {
            values.append("Vladar relevantne kuće")
        }
        if ["Jupiter", "Venera"].contains(planet) { values.append("Prirodni benefik") }
        if ["Sunce", "Mars", "Saturn"].contains(planet) { values.append("Prirodni malefik") }
        if ["Mjesec", "Merkur"].contains(planet) { values.append("Uvjetna planetarna priroda") }
        return values
    }

    private static func compatibility(context: SahamaChartContext, lord: String,
                                      relevantHouse: Int?) -> [SahamaYogaAssessment] {
        let groups = (try? PL9Tajika.activeYogas(positions: context.chart.positions,
                                               ascendantSign: context.chart.ascendantSign)) ?? []
        var rows: [SahamaYogaAssessment] = []
        for name in names {
            let group = groups.first { $0.name == name }
            let supported = PL9Tajika.supportedNames.contains(name)
            if ["Ishkavala", "Induvara", "Kutta", "Durupha"].contains(name) {
                rows.append(make(name, lord: lord, found: supported ? group != nil : nil,
                                 participants: group?.formations.flatMap(\.participants) ?? [lord],
                                 verification: .documentedVariant, note: "Postojeći PL9 profil; nije potvrda klasične metode."))
            } else {
                for other in Tajika.planets where other != lord {
                    let forms = group?.formations.filter { $0.pair.contains(lord) && $0.pair.contains(other) } ?? []
                    rows.append(make(name, lord: lord, counterpart: other,
                                     roles: roles(for: other, context: context, relevantHouse: relevantHouse),
                                     found: supported ? !forms.isEmpty : nil,
                                     helpers: Tajika.planets.filter { helper in forms.contains { $0.helpers.contains(helper) } },
                                     participants: [lord, other], verification: .documentedVariant,
                                     note: "Postojeći PL9 profil; nije potvrda klasične metode."))
                }
            }
        }
        return rows
    }

    private static func make(_ name: String, lord: String, counterpart: String? = nil,
                             roles: [String] = [], found: Bool?, helpers: [String] = [],
                             participants: [String]? = nil,
                             verification: SahamaVerification = .unverified,
                             note: String? = nil) -> SahamaYogaAssessment {
        SahamaYogaAssessment(name: name, counterpart: counterpart, roles: roles, found: found,
                             verification: verification,
                             participants: participants ?? [lord], helpers: helpers,
                             sourceReferences: [source(name)], note: note)
    }

    private static func source(_ name: String) -> SahamaSourceReference {
        let sections: [String: (String, String, String)] = [
            "Ishkavala": ("3.2", "Saṃjñātantra 2.17", "253–257"),
            "Induvara": ("3.2", "Saṃjñātantra 2.17", "253–257"),
            "Ithasala": ("3.3", "Tājikālaṃkāra; Tājikayogasudhānidhi 6.7; ancient commentator", "257–275"),
            "Isarapha": ("3.4", "Tājikabhūṣaṇa 4.10", "273–275"),
            "Nakta": ("3.5", "Saṃjñātantra 2.25–27; Tājikayogasudhānidhi 6.14–15", "277–281"),
            "Yamaya": ("3.6", "Tājikabhūṣaṇa 4.13; Saṃjñātantra 2.29–30", "281–285"),
            "Manau": ("3.7", "Tājikayogasudhānidhi 6.19; Manuṣyajātaka 3.8", "285–293"),
            "Kambula": ("3.8", "Kambūla subdivisions", "293–329"),
            "Gairi-Kambula": ("3.9", "Tājikayogasudhānidhi 6.25–26; Saṃjñātantra 2.58–60", "329–331"),
            "Khallasara": ("3.10", "Tājikayogasudhānidhi 6.27; Balabhadra's discussion", "331–335"),
            "Radda": ("3.11", "Tājikayogasudhānidhi 6.28", "335–337"),
            "Duparikutha": ("3.12", "Tājikabhūṣaṇa 4.27", "341"),
            "Duttota": ("3.13", "Jīrṇatājika", "343–347"),
            "Tambira": ("3.14", "Hāyanasindhu", "347–349"),
            "Kutta": ("3.15", "Tājikabhūṣaṇa 4.29a", "349"),
            "Durupha": ("3.16", "Tājikabhūṣaṇa 4.30; Saṃjñātantra 2.73–74", "351–353")
        ]
        let entry = sections[name]!
        return SahamaSourceReference(id: "haya.yoga." + name, chapter: entry.0,
                                     passage: entry.1, pages: entry.2)
    }
}
