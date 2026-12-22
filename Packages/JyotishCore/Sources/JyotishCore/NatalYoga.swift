import Foundation

/// Active natal formations from the project's single Python yoga registry.
/// Annual Tajika calculations and planetary strength calculations are separate.
public enum NatalYoga {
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
        func related(_ a: String, _ b: String) -> Bool {
            // Includes one-way positive aspects and placement in the other's
            // sign, as in the original registry's _relation_types.
            a != b && (c.sameSign(a,b) || c.aspect(a,b) || c.aspect(b,a)
                || Astro.signLords[c.sign(a)] == b || Astro.signLords[c.sign(b)] == a)
        }
        func kendraLagnaOrMoon(_ p: String) -> Bool {
            kendras.contains(c.house(p)) || (p != "Mjesec" && kendras.contains(c.house(p, reference: "Chandra Lagna")))
        }

        let mahapurusha = [
            ("ruchaka", "Ruchaka", "Hrabrost i odlučnost.", "Mars"),
            ("bhadra", "Bhadra", "Razboritost i govorništvo.", "Merkur"),
            ("hamsa", "Hamsa", "Mudrost i duhovnost.", "Jupiter"),
            ("malavya", "Malavya", "Sklad i životna udobnost.", "Venera"),
            ("sasa", "Sasa", "Disciplina i upravljanje.", "Saturn")
        ]
        for (id, name, meaning, p) in mahapurusha {
            add(id, name, meaning, kendras.contains(c.house(p)) && c.ownOrExalted(p), [p])
        }

        let adjacentPool = ["Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        let moonReference = "Chandra Lagna"
        let moonSecond = occupants([2], reference: moonReference, pool: adjacentPool)
        let moonTwelfth = occupants([12], reference: moonReference, pool: adjacentPool)
        add("sunapha", "Sunapha", "Samostalnost i materijalna sredstva.", !moonSecond.isEmpty && moonTwelfth.isEmpty, moonSecond, reference: moonReference)
        add("anapha", "Anapha", "Samostalnost i dobar ugled.", moonSecond.isEmpty && !moonTwelfth.isEmpty, moonTwelfth, reference: moonReference)
        add("durudhara", "Durudhara", "Podrška i životna udobnost.", !moonSecond.isEmpty && !moonTwelfth.isEmpty, moonSecond + moonTwelfth, reference: moonReference)
        let kemadrumaCancelled = planets.contains { $0 != "Mjesec" && kendras.contains(c.house($0, reference: moonReference)) }
            || kendras.contains(c.house("Mjesec")) || c.sameSign("Jupiter", "Mjesec")
            || c.aspect("Jupiter", "Mjesec") || c.isOwn("Mjesec") || c.isExalted("Mjesec")
            || c.house("Sunce", reference: moonReference) == 7
        add("kemadruma", "Kemadruma", "Osamljenost i oskudna podrška.", moonSecond.isEmpty && moonTwelfth.isEmpty && !kemadrumaCancelled, ["Mjesec"], reference: moonReference)
        let adhi = occupants([6,7,8], reference: moonReference, pool: ["Merkur", "Jupiter", "Venera"])
        add("adhi_yoga", "Adhi", "Podrška i društveni položaj.", !adhi.isEmpty, adhi, reference: moonReference)
        let jupiterAngular = kendras.contains(c.house("Jupiter")) || kendras.contains(c.house("Jupiter", reference: moonReference))
        let supported = ["Mjesec", "Merkur", "Venera"].contains { (c.sign($0) - c.sign("Jupiter")) % 6 == 0 }
        let eligible = !c.isCombust("Jupiter") && !["pad", "neprijateljski"].contains(c.dignity("Jupiter"))
        add("gajakesari", "Gaja Kesari", "Znanje i društveni ugled.", jupiterAngular && supported && eligible, ["Mjesec", "Jupiter"], reference: kendras.contains(c.house("Jupiter")) ? "Lagna" : moonReference)
        add("chandra_mangala", "Chandra Mangala", "Poduzetnost i stjecanje sredstava.", c.sameSign("Mjesec", "Mars"), ["Mjesec", "Mars"])
        let tenth = occupants([10], reference: moonReference, pool: planets.filter { $0 != "Mjesec" })
        add("amala_from_moon", "Amala", "Čestitost i trajan ugled.", tenth.count == 1 && c.isNaturalBenefic(tenth[0]), tenth, reference: moonReference)

        let sunSecond = occupants([2], reference: "Surya", pool: adjacentPool)
        let sunTwelfth = occupants([12], reference: "Surya", pool: adjacentPool)
        add("vesi", "Vesi", "Samostalno i odmjereno djelovanje.", !sunSecond.isEmpty, sunSecond, reference: "Surya")
        add("vosi", "Vosi", "Sposobnosti i društveno djelovanje.", !sunTwelfth.isEmpty, sunTwelfth, reference: "Surya")
        add("ubhayachari", "Ubhayachari", "Uravnoteženost i društveni ugled.", !sunSecond.isEmpty && !sunTwelfth.isEmpty, sunSecond + sunTwelfth, reference: "Surya")
        add("budha_aditya", "Budha Aditya", "Razum i izražavanje.", c.sameSign("Sunce", "Merkur"), ["Sunce", "Merkur"])

        for kh in kendras.sorted() {
            for th in trikonas.sorted() where kh != th {
                let kl = c.houseLord(kh), tl = c.houseLord(th)
                add("raja_yoga_sweep", "Raja", "Položaj i ostvarenje ciljeva.", related(kl,tl), [kl,tl], instance: "\(kh)-\(th)")
            }
        }
        let lord9 = c.houseLord(9), lord10 = c.houseLord(10), lagnaLord = c.houseLord(1)
        add("dharma_karmadhipati_yoga", "Dharma Karmadhipati", "Svrha i poslovni uspjeh.", related(lord9,lord10), [lord9,lord10])
        for p in planets {
            let ruled = Set((1...12).filter { c.houseLord($0) == p })
            let yogakaraka = (!ruled.intersection([4,7,10]).isEmpty && !ruled.intersection(trikonas).isEmpty)
                || (!ruled.intersection(kendras).isEmpty && !ruled.intersection([5,9]).isEmpty)
            add("yogakaraka", "Yogakaraka", "Nositelj napretka i položaja.", yogakaraka, [p], instance: p)
        }
        let akLords = kendras.union(trikonas).sorted().map { c.houseLord($0) }.filter { related(c.atmakaraka,$0) }
        add("atmakaraka_raja_yoga", "Atmakaraka Raja", "Osobno vodstvo i ostvarenje.", !akLords.isEmpty, [c.atmakaraka] + akLords)
        let dhanaHouses = [1,2,5,9,11]
        for (index,h1) in dhanaHouses.enumerated() {
            for h2 in dhanaHouses.dropFirst(index + 1) {
                let l1 = c.houseLord(h1), l2 = c.houseLord(h2)
                add("dhana_yoga_lords", "Dhana", "Stjecanje i financijske mogućnosti.", related(l1,l2), [l1,l2], instance: "\(h1)-\(h2)")
            }
        }
        let dhanaPlacement = occupants([2,11]).filter { c.isNaturalBenefic($0) }
        add("dhana_yoga_benefic_placement", "Dhana · položaj", "Podrška prihodima i imovini.", !dhanaPlacement.isEmpty, dhanaPlacement)

        let exaltationSigns = ["Sunce":0, "Mjesec":1, "Mars":9, "Merkur":5, "Jupiter":3, "Venera":11, "Saturn":6]
        for p in planets where c.isDebilitated(p) {
            let disp = Astro.signLords[c.sign(p)]
            let exaltLord = Astro.signLords[exaltationSigns[p]!]
            let exaltedHere = planets.first { exaltationSigns[$0] == c.sign(p) }
            let exaltedHereLink = exaltedHere.map { $0 != p && (c.sameSign(p,$0) || c.aspect($0,p)) } ?? false
            let cancelled = kendraLagnaOrMoon(disp) || kendraLagnaOrMoon(exaltLord)
                || c.sameSign(p,disp) || c.aspect(disp,p) || exaltedHereLink || c.isExalted(disp)
            add("neecha_bhanga", "Neecha Bhanga", "Ublažavanje planetarnog pada.", cancelled, [p], instance: p)
        }
        for (id,name,meaning,house) in [
            ("harsha_yoga", "Harsha", "Svladavanje protivnika i prepreka.", 6),
            ("sarala_yoga", "Sarala", "Otpornost u teškoćama.", 8),
            ("vimala_yoga", "Vimala", "Samostalnost i razborito raspolaganje.", 12)
        ] {
            let lord = c.houseLord(house)
            add(id,name,meaning,dusthanas.contains(c.house(lord)),[lord])
        }
        for (index,p1) in planets.enumerated() {
            for p2 in planets.dropFirst(index + 1) {
                add("parivartana_yoga", "Parivartana", "Uzajamna povezanost životnih područja.", c.hasExchange(p1,p2), [p1,p2], instance: "\(p1)-\(p2)")
            }
        }

        let goodHouses = kendras.union(trikonas)
        add("lakshmi_yoga", "Lakshmi", "Blagostanje i povoljne prilike.",
            (c.isOwn(lagnaLord) || c.isExalted(lagnaLord)) && (c.isOwn(lord9) || c.isExalted(lord9))
                && goodHouses.contains(c.house(lord9)), [lagnaLord,lord9])
        let learnedPlanets = ["Jupiter", "Venera", "Merkur"]
        add("saraswati_yoga", "Saraswati", "Učenje, govor i umjetnost.", learnedPlanets.allSatisfy { goodHouses.union([2]).contains(c.house($0)) }
            && c.ownOrExalted("Jupiter"), learnedPlanets)
        func linkedToJupiter(_ p: String) -> Bool { c.sameSign("Jupiter",p) || c.aspect(p,"Jupiter") || c.aspect("Jupiter",p) }
        add("kalanidhi_yoga", "Kalanidhi", "Znanje i stvaralačke sposobnosti.", [2,5,9].contains(c.house("Jupiter"))
            && linkedToJupiter("Venera") && linkedToJupiter("Merkur"), learnedPlanets)
        let benefics = planets.filter { c.isNaturalBenefic($0) }
        let vasumatiLagna = occupants([3,6,10,11], pool: benefics)
        let vasumatiMoon = occupants([3,6,10,11], reference: moonReference, pool: benefics)
        let vasumati = vasumatiLagna.isEmpty ? vasumatiMoon : vasumatiLagna
        add("vasumati_yoga", "Vasumati", "Postupno materijalno napredovanje.", !vasumati.isEmpty, vasumati,
            reference: vasumatiLagna.isEmpty ? moonReference : "Lagna")
        let lagnadhi = occupants([6,7,8], pool: benefics)
        add("lagnadhi_yoga", "Lagnadhi", "Podrška i društveni uspjeh.", !lagnadhi.isEmpty, lagnadhi)
        add("chamara_yoga", "Chamara", "Ugled, znanje i poštovanje.", c.isExalted(lagnaLord) && kendras.contains(c.house(lagnaLord))
            && lagnaLord != "Jupiter" && (c.sameSign(lagnaLord,"Jupiter") || c.aspect("Jupiter",lagnaLord)), [lagnaLord,"Jupiter"])
        let daridra = [2,11].map { c.houseLord($0) }.filter { dusthanas.contains(c.house($0)) }
        add("daridra_yoga", "Daridra", "Poteškoće s financijskim sredstvima.", !daridra.isEmpty, daridra)
        add("shakata_dosha_moon_jupiter", "Shakata · Mjesec–Jupiter", "Promjenjivost sreće i sredstava.",
            dusthanas.contains(Astro.house(sign:c.sign("Mjesec"),ascendantSign:c.sign("Jupiter"))), ["Mjesec","Jupiter"], reference: moonReference)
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
