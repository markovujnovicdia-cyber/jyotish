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

    public static func evaluate(
        context: SahamaChartContext, sahamaLord: String,
        relevantHouse: Int? = nil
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
                    found = applying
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
                            guard !pair.contains(name), abs(positions[name]!.speed) < abs(fast.speed) else { return false }
                            let point = positions[name]!
                            let separation = (fast.signIndex - point.signIndex + 12) % 12
                            return [0, 3, 6, 9].contains(separation)
                                && abs(point.degree - fast.degree) <= Tajika.deeptamsha[name]!
                        }
                        found = !helpers.isEmpty
                    } else { found = false }
                    note = "Dokazan dovoljan uvjet: glavna Ithasala i neprijateljski kontakt Marsa/Saturna unutar njegova orbisa."
                case "Kambula":
                    found = false
                    if applying, !pair.contains("Mjesec"),
                       (currentRelation(positions["Mjesec"]!, principal).ithasala == true ||
                       currentRelation(positions["Mjesec"]!, other).ithasala == true) {
                        found = true; helpers = ["Mjesec"]
                    }
                    note = "Strukturni uvjet s Mjesečevom vezom prema barem jednom članu para; ne određuje šesnaest kvalitativnih podvrsta."
                case "Radda":
                    var reasons: [String] = []
                    if applying {
                        for member in pair {
                            let house = houses[member]!
                            if positions[member]!.isRetrograde { reasons.append("\(member) je retrogradan") }
                            if [6, 8, 12].contains(house) { reasons.append("\(member) u \(house). kući") }
                            if context.heliacalVisibility[member] == false { reasons.append("\(member) nakon helijakalnog zalaska") }
                        }
                        if let fast = relation.faster {
                            let slow = fast.name == principal.name ? other : principal
                            let f = houses[fast.name]!, s = houses[slow.name]!
                            if f % 3 == 0 && s % 3 == 1 { reasons.append("Odgoda · brži u padajućoj, sporiji u kutnoj kući") }
                            if f % 3 == 1 && s % 3 == 0 { reasons.append("Brži u kutnoj, sporiji u padajućoj kući") }
                        }
                    }
                    found = !reasons.isEmpty
                    note = reasons.isEmpty ? "Nije utvrđena slabost iz dostupnih podataka." : reasons.joined(separator: " · ")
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
                    let moon = positions["Mjesec"]!
                    found = applying && !pair.contains("Mjesec") && !signAspect(moon, principal) && !signAspect(moon, other)
                    note = "Balabhadra, bilj. 45 · postojeća Ithasala i Mjesec bez aspekta na oba planeta."
                case "Gairi-Kambula":
                    let moon = positions["Mjesec"]!
                    if !applying || pair.contains("Mjesec") || signAspect(moon, principal) || signAspect(moon, other) {
                        found = false
                    } else if let future = context.lunarIngress, let incoming = future["Mjesec"],
                              incoming.signIndex == (moon.signIndex + 1) % 12 {
                        helpers = Tajika.planets.filter { name in
                            guard name != "Mjesec", let receiver = future[name] else { return false }
                            let sign = incoming.signIndex
                            return (Astro.signLords[sign] == name || PlanetDignity.exaltation[name]?.0 == sign)
                                && currentRelation(incoming, receiver).ithasala == true
                        }
                        found = !helpers.isEmpty
                    }
                    note = "Mjesec bez aspekta na par u Ithasali. Nakon ulaska u novi znak provjerava se veza s njegovim vladarom ili planetom egzaltacije."
                case "Duparikutha":
                    if !applying { found = false }
                    else if let fast = relation.faster {
                        let slow = fast.name == principal.name ? other : principal
                        let triplicity = context.isDay ? Varsheshwara.triplicityDay : Varsheshwara.triplicityNight
                        found = (ownOrExalted(slow) || triplicity[slow.signIndex] == slow.name)
                            && !hasDignity(fast) && triplicity[fast.signIndex] != fast.name
                        note = "Sporiji planet (\(slow.name)) u vlastitom znaku, egzaltaciji ili triplicitetu. Brži (\(fast.name)) bez dostojanstva."
                    }
                case "Tambira":
                    if applying { found = false }
                    else {
                        for donor in [principal, other] where donor.degree >= 29 && donor.speed > 0 && hasDignity(donor) {
                            for name in Tajika.planets where !pair.contains(name) {
                                let receiver = positions[name]!
                                let gap = Astro.normalize(receiver.longitude - donor.longitude)
                                guard receiver.signIndex == (donor.signIndex + 1) % 12,
                                      hasDignity(receiver), donor.speed > abs(receiver.speed),
                                      gap <= min(Tajika.deeptamsha[donor.name]!, Tajika.deeptamsha[name]!) else { continue }
                                helpers.append(name)
                            }
                        }
                        found = !helpers.isEmpty
                    }
                    note = "Bez izravne Ithasale. Planet s dostojanstvom u posljednjem stupnju približava se trećem planetu s dostojanstvom u idućem znaku unutar oba orbisa."
                default:
                    verification = .unverified
                }
                if found == nil && verification == .verified && !applying && !["Nakta", "Yamaya"].contains(name) { found = false }
                result.append(make(name, lord: sahamaLord, counterpart: otherName,
                                   roles: roles, found: found, helpers: helpers,
                                   participants: pair, verification: verification, note: note))
            }
        }
        let kutta = kuttaCondition(principal, context: context)
        result.append(make("Kutta", lord: sahamaLord, found: kutta, verification: .verified,
            note: kutta == nil ? "Nedostaje podatak o helijakalnom izlasku." :
                "Dostojanstvo, kutna kuća, aspekt lagne, dobročinitelji bez štetnika, izravno gibanje, izlazak i vremenska snaga."))
        let reasons = weaknesses(principal, house: houses[sahamaLord]!, context: context)
        result.append(make("Durupha", lord: sahamaLord, found: reasons.isEmpty ? nil : true,
                           verification: .verified,
                           note: reasons.isEmpty ? "Nije utvrđena slabost iz dostupnih podataka."
                             : reasons.joined(separator: " · ")))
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
        guard let r = try? Tajika.relation(a, b) else {
            return CurrentRelation(ithasala: nil, isarapha: nil, faster: nil)
        }
        let faster: PlanetPosition? = abs(a.speed) == abs(b.speed) ? nil : (r.faster == a.name ? a : b)
        return CurrentRelation(ithasala: r.ithasala, isarapha: r.isarapha, faster: faster)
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

    /// HR 2.5. Musallaha uses ninth-parts, separately from the day/night triplicity.
    private static func hasDignity(_ p: PlanetPosition) -> Bool {
        if ownOrExalted(p) || PlanetaryStrength.huddaLord(sign: p.signIndex, degree: p.degree) == p.name
            || PlanetaryStrength.decanLord(sign: p.signIndex, degree: p.degree) == p.name { return true }
        guard let ninth = try? Varga.d9.signIndex(longitude: p.longitude) else { return false }
        return Astro.signLords[ninth] == p.name
    }

    // Vāmana, HR p. 107. Only the seven moving planets participate in yogas.
    private static func malefics(_ points: [String:PlanetPosition]) -> [String] {
        var names = ["Sunce","Mars","Saturn","Rahu"]
        if Astro.normalize(points["Mjesec"]!.longitude - points["Sunce"]!.longitude) >= 180 {
            names.append("Mjesec")
        }
        if names.contains(where: { points[$0]?.signIndex == points["Merkur"]?.signIndex }) {
            names.append("Merkur")
        }
        return names
    }

    // HR 3.16, p. 351. A weakness of a single planet is independent of Radda.
    private static func weaknesses(_ p: PlanetPosition, house: Int, context: SahamaChartContext) -> [String] {
        let points = context.chart.positions
        var reasons: [String] = []
        if p.isRetrograde { reasons.append("Retrogradnost") }
        if [6,8,12].contains(house) { reasons.append("Položaj u \(house). kući") }
        if context.heliacalVisibility[p.name] == false { reasons.append("Helijakalni zalazak") }
        if Astro.signLords[(p.signIndex+6)%12] == p.name { reasons.append("Nasuprot vlastitom znaku") }
        for name in malefics(points) where name != p.name {
            guard let other = points[name], signAspect(p,other) else { continue }
            reasons.append("Aspekt ili konjunkcija · \(name)")
        }
        for name in Tajika.planets where name != p.name {
            let other = points[name]!
            if isFallen(other), currentRelation(p,other).ithasala == true {
                reasons.append("Ithasala s planetom u padu · \(name)")
            }
        }
        if p.name == "Mjesec" {
            let sun = points["Sunce"]!
            if Astro.house(sign:p.signIndex,ascendantSign:sun.signIndex) == 12 {
                reasons.append("Dvanaesti znak od Sunca")
            }
            if (195..<225).contains(p.longitude) { reasons.append("Druga polovica Vage ili prva polovica Škorpiona") }
            let lord = Astro.signLords[p.signIndex]
            if lord != p.name && !signAspect(p,points[lord]!) { reasons.append("Bez aspekta vladara znaka · \(lord)") }
            if Astro.normalize(p.longitude - sun.longitude) >= 180 { reasons.append("Mjesec u opadanju") }
        }
        return reasons
    }

    private static func kuttaCondition(_ p: PlanetPosition, context: SahamaChartContext) -> Bool? {
        let chart = context.chart, points = chart.positions
        let sun = points["Sunce"]!
        let arc = Astro.normalize(chart.ascendantLongitude - sun.longitude)
        let masculine = ["Sunce","Mars","Jupiter"].contains(p.name)
        let hasTime = masculine ? (arc > 0 && arc < 180) : (arc > 180 && arc < 360)
        guard hasDignity(p), hasTime, p.speed > 0,
              (p.signIndex - chart.ascendantSign) % 3 == 0,
              Tajika.aspect(signA: p.signIndex, signB: chart.ascendantSign) != nil else { return false }
        let harmful = malefics(points)
        func contacts(_ name: String) -> Bool {
            guard name != p.name, let other = points[name] else { return false }
            return signAspect(other, p)
        }
        guard !harmful.contains(where: contacts),
              Tajika.planets.contains(where: { !harmful.contains($0) && contacts($0) }) else { return false }
        return context.heliacalVisibility[p.name]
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
