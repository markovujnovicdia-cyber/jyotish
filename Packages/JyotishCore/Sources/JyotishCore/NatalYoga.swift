import Foundation

/// BPHS. Only families with a supported positional rule appear in the report.
public enum NatalYoga {
    public static let sources = [
        "ruchaka": "BPHS 75.1–2",
        "bhadra": "BPHS 75.1–2",
        "hamsa": "BPHS 75.1–2",
        "malavya": "BPHS 75.1–2",
        "sasa": "BPHS 75.1–2",
        "anapha": "BPHS 37.7–10",
        "sunapha": "BPHS 37.7–10",
        "durudhara": "BPHS 37.7–10",
        "kemadruma": "BPHS 37.11–13",
        "adhi_yoga": "BPHS 37.5",
        "vasumati_yoga": "BPHS 37.6",
        "gajakesari": "BPHS 36.3–4",
        "amala_from_moon": "BPHS 36.5–6",
        "vesi": "BPHS 38.1",
        "vosi": "BPHS 38.1",
        "ubhayachari": "BPHS 38.1",
        "raja_yoga_sweep": "BPHS 34.11–15",
        "dharma_karmadhipati_yoga": "BPHS 34.11–15",
        "yogakaraka": "BPHS 34.11–15",
        "kalanidhi_yoga": "BPHS 36.31–32",
        "lagnadhi_yoga": "BPHS 36.37",
        "chamara_yoga": "BPHS 36.11–12",
        "rajju": "BPHS 35.7",
        "musala": "BPHS 35.7",
        "nala": "BPHS 35.7",
        "mala_yoga": "BPHS 35.8",
        "sarpa_yoga": "BPHS 35.8",
        "gada_yoga": "BPHS 35.9–11",
        "sakata_yoga": "BPHS 35.9–11",
        "vihaga_yoga": "BPHS 35.9–11",
        "sringataka_yoga": "BPHS 35.9–11",
        "hala_yoga": "BPHS 35.9–11",
        "vajra_yoga": "BPHS 35.9–11",
        "yava_yoga": "BPHS 35.9–11",
        "kamala_yoga": "BPHS 35.12",
        "vapi_yoga": "BPHS 35.12",
        "yupa_yoga": "BPHS 35.13",
        "sara_yoga": "BPHS 35.13",
        "sakti_yoga": "BPHS 35.13",
        "danda_yoga": "BPHS 35.13",
        "nauka_yoga": "BPHS 35.14",
        "kuta_yoga": "BPHS 35.14",
        "chatra_yoga": "BPHS 35.14",
        "chapa_yoga": "BPHS 35.14",
        "ardhachandra_yoga": "BPHS 35.14",
        "chakra_yoga": "BPHS 35.15",
        "samudra_yoga": "BPHS 35.15",
        "gola_yoga": "BPHS 35.16–17",
        "yuga_yoga": "BPHS 35.16–17",
        "sula_yoga": "BPHS 35.16–17",
        "kedara_yoga": "BPHS 35.16–17",
        "pasha_yoga": "BPHS 35.16–17",
        "dama_yoga": "BPHS 35.16–17",
        "vina_yoga": "BPHS 35.16–17",
    ]
    public static let unconfirmed: Set<String> = [
        "atmakaraka_raja_yoga",
        "budha_aditya",
        "chandra_mangala",
        "daridra_yoga",
        "dhana_yoga_benefic_placement",
        "dhana_yoga_lords",
        "harsha_yoga",
        "lakshmi_yoga",
        "neecha_bhanga",
        "parivartana_yoga",
        "sarala_yoga",
        "saraswati_yoga",
        "shakata_dosha_moon_jupiter",
        "vimala_yoga",
    ]

    public static func calculate(chart: Chart) throws -> [NatalYogaResult] {
        let c = try NatalYogaContext(chart: chart)
        let planets = NatalYogaContext.planets
        let kendras = NatalYogaContext.kendras
        let trikonas = NatalYogaContext.trikonas
        let dusthanas = NatalYogaContext.dusthanas
        var result: [NatalYogaResult] = []
        func add(_ id: String, _ name: String, _ meaning: String, _ present: Bool,
                 _ participants: [String], reference: String = "Lagna", instance: String = "") {
            guard present else { return }
            result.append(NatalYogaResult(id: instance.isEmpty ? id : "\(id):\(instance)",
                familyID: id, name: name, meaning: meaning,
                planets: Array(Set(participants)).sorted(), reference: reference))
        }
        func occupants(_ houses: Set<Int>, reference: String = "Lagna", pool: [String]? = nil) -> [String] {
            (pool ?? planets).filter { houses.contains(c.house($0, reference: reference)) }
        }
        func fullAspect(_ a: String, _ b: String) -> Bool {
            let house = Astro.house(sign: c.sign(b), ascendantSign: c.sign(a))
            return house == 7 || (a == "Jupiter" && [5,9].contains(house))
                || (a == "Mars" && [4,8].contains(house)) || (a == "Saturn" && [3,10].contains(house))
        }
        let moonWaxing = Astro.normalize(c.longitude("Mjesec") - c.longitude("Sunce")) < 180
        let mercuryBenefic = try !ShadbalaTimeStrength.isMercuryMalefic(positions: chart.positions)
        let benefics = planets.filter { ["Jupiter","Venera"].contains($0) ||
            ($0 == "Mjesec" && moonWaxing) || ($0 == "Merkur" && mercuryBenefic) }
        let malefics = planets.filter { !benefics.contains($0) }
        func related(_ k: String, _ t: String) -> Bool {
            guard k != t, !dusthanas.map({ c.houseLord($0) }).contains(where: { $0 == k || $0 == t }) else { return false }
            return c.hasExchange(k,t) || kendras.contains(c.house(t)) || trikonas.contains(c.house(k))
                || (c.sameSign(k,t) && kendras.union(trikonas).contains(c.house(k)))
                || (fullAspect(k,t) && fullAspect(t,k))
        }

        let mahapurusha = [
            ("ruchaka", "Ruchaka", "Tehnička konfiguracija planeta", "Mars"),
            ("bhadra", "Bhadra", "Tehnička konfiguracija planeta", "Merkur"),
            ("hamsa", "Hamsa", "Tehnička konfiguracija planeta", "Jupiter"),
            ("malavya", "Malavya", "Tehnička konfiguracija planeta", "Venera"),
            ("sasa", "Sasa", "Tehnička konfiguracija planeta", "Saturn")
        ]
        for (id, name, meaning, p) in mahapurusha {
            add(id, name, meaning, kendras.contains(c.house(p)) && c.ownOrExalted(p), [p])
        }

        let adjacentPool = ["Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        let moonReference = "Chandra Lagna"
        let moonSecond = occupants([2], reference: moonReference, pool: adjacentPool)
        let moonTwelfth = occupants([12], reference: moonReference, pool: adjacentPool)
        add("sunapha", "Sunapha", "Tehnička konfiguracija planeta", !moonSecond.isEmpty && moonTwelfth.isEmpty, moonSecond, reference: moonReference)
        add("anapha", "Anapha", "Tehnička konfiguracija planeta", moonSecond.isEmpty && !moonTwelfth.isEmpty, moonTwelfth, reference: moonReference)
        add("durudhara", "Durudhara", "Tehnička konfiguracija planeta", !moonSecond.isEmpty && !moonTwelfth.isEmpty, moonSecond + moonTwelfth, reference: moonReference)
        let kemadrumaCancelled = adjacentPool.contains {
            c.sameSign($0,"Mjesec") || kendras.contains(c.house($0))
        }
        add("kemadruma", "Kemadruma", "Tehnička konfiguracija planeta", moonSecond.isEmpty && moonTwelfth.isEmpty && !kemadrumaCancelled, ["Mjesec"], reference: moonReference)
        let adhi = occupants([6,7,8], reference: moonReference, pool: benefics)
        add("adhi_yoga", "Adhi", "Tehnička konfiguracija planeta", Set(adhi.map { c.house($0, reference: moonReference) }) == [6,7,8], adhi, reference: moonReference)
        let jupiterAngular = kendras.contains(c.house("Jupiter")) || kendras.contains(c.house("Jupiter", reference: moonReference))
        let supported = benefics.contains { $0 != "Jupiter" && (c.sameSign($0,"Jupiter") || fullAspect($0,"Jupiter")) }
        let eligible = !c.isCombust("Jupiter") && !["pad", "neprijateljski"].contains(c.dignity("Jupiter"))
        add("gajakesari", "Gaja Kesari", "Tehnička konfiguracija planeta", jupiterAngular && supported && eligible, ["Mjesec", "Jupiter"], reference: kendras.contains(c.house("Jupiter")) ? "Lagna" : moonReference)
        for reference in ["Lagna", moonReference] {
            let tenth = occupants([10], reference: reference)
            add("amala_from_moon", "Amala", "Tehnička konfiguracija planeta", tenth.count == 1 && benefics.contains(tenth[0]), tenth, reference: reference, instance: reference)
        }

        let sunSecond = occupants([2], reference: "Surya", pool: adjacentPool)
        let sunTwelfth = occupants([12], reference: "Surya", pool: adjacentPool)
        add("vesi", "Vesi", "Tehnička konfiguracija planeta", !sunSecond.isEmpty, sunSecond, reference: "Surya")
        add("vosi", "Vosi", "Tehnička konfiguracija planeta", !sunTwelfth.isEmpty, sunTwelfth, reference: "Surya")
        add("ubhayachari", "Ubhayachari", "Tehnička konfiguracija planeta", !sunSecond.isEmpty && !sunTwelfth.isEmpty, sunSecond + sunTwelfth, reference: "Surya")

        for kh in kendras.sorted() {
            for th in trikonas.sorted() where kh != th {
                let kl = c.houseLord(kh), tl = c.houseLord(th)
                add("raja_yoga_sweep", "Raja", "Tehnička konfiguracija planeta", related(kl,tl), [kl,tl], instance: "\(kh)-\(th)")
            }
        }
        let lord9 = c.houseLord(9), lord10 = c.houseLord(10), lagnaLord = c.houseLord(1)
        add("dharma_karmadhipati_yoga", "Dharma Karmadhipati", "Tehnička konfiguracija planeta", related(lord10,lord9), [lord9,lord10])
        for p in planets {
            let ruled = Set((1...12).filter { c.houseLord($0) == p })
            let yogakaraka = (!ruled.intersection([4,7,10]).isEmpty && !ruled.intersection(trikonas).isEmpty)
                || (!ruled.intersection(kendras).isEmpty && !ruled.intersection([5,9]).isEmpty)
            add("yogakaraka", "Yogakaraka", "Tehnička konfiguracija planeta", yogakaraka, [p], instance: p)
        }
        let learned = ["Jupiter", "Venera", "Merkur"]
        add("kalanidhi_yoga", "Kalanidhi", "Tehnička konfiguracija planeta", [2,5].contains(c.house("Jupiter"))
            && fullAspect("Venera","Jupiter") && fullAspect("Merkur","Jupiter"), learned)
        let growth = occupants([3,6,10,11], reference: moonReference, pool: learned.filter(benefics.contains))
        add("vasumati_yoga", "Dhana od Mjeseca", "Tehnička konfiguracija planeta", growth.count == 3, growth, reference: moonReference)
        let lagnadhi = occupants([7,8], pool: benefics)
        let clear = lagnadhi.allSatisfy { p in !malefics.contains { c.sameSign($0,p) || fullAspect($0,p) } }
        add("lagnadhi_yoga", "Lagnadhi", "Tehnička konfiguracija planeta", clear && Set(lagnadhi.map { c.house($0) }) == [7,8], lagnadhi)
        add("chamara_yoga", "Chamara", "Tehnička konfiguracija planeta", c.isExalted(lagnaLord) && kendras.contains(c.house(lagnaLord))
            && fullAspect("Jupiter",lagnaLord), [lagnaLord,"Jupiter"], instance: "lord")
        for h in [1,9,10,7] {
            let pair = occupants([h], pool: benefics)
            add("chamara_yoga", "Chamara", "Tehnička konfiguracija planeta", pair.count >= 2, pair, instance: String(h))
        }
        result.append(contentsOf: NatalNabhasa.evaluate(c))
        return result
    }

    /// One concise row per active family; the full formations remain available.
    public static func summary(_ results: [NatalYogaResult]) -> [NatalYogaResult] {
        var seen: Set<String> = []
        return results.filter { seen.insert($0.familyID).inserted }.map { first in
            let matching = results.filter { $0.familyID == first.familyID }
            return NatalYogaResult(id: first.familyID, familyID: first.familyID, name: first.name,
                meaning: first.meaning, planets: Array(Set(matching.flatMap(\.planets))).sorted(),
                reference: first.reference, category: first.category, isBaseClassification: first.isBaseClassification)
        }
    }
}
