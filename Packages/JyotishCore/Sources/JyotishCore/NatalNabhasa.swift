import Foundation

/// Presence-only port of the existing Python Nabhasa rules. Seven classical
/// planets form these patterns; Rahu and Ketu never enter occupancy counts.
/// The Moon and Mercury follow that engine's one default benefic convention.
enum NatalNabhasa {
    static let sankhyaIDs: Set<String> = [
        "gola_yoga", "yuga_yoga", "sula_yoga", "kedara_yoga",
        "pasha_yoga", "dama_yoga", "vina_yoga"
    ]

    static func evaluate(_ context: NatalYogaContext) -> [NatalYogaResult] {
        evaluate(positions: context.positions, ascendantSign: context.ascendantSign)
    }

    static func evaluate(positions: [String: PlanetPosition], ascendantSign: Int) -> [NatalYogaResult] {
        let seven = PlanetaryStrength.planets
        guard (0..<12).contains(ascendantSign), seven.allSatisfy({ name in
            guard let point = positions[name] else { return false }
            return point.name == name && point.longitude.isFinite && (0..<360).contains(point.longitude)
        }) else { return [] }
        let benefics: Set<String> = ["Mjesec", "Merkur", "Jupiter", "Venera"]
        let malefics: Set<String> = ["Sunce", "Mars", "Saturn"]
        let houses = Dictionary(uniqueKeysWithValues: seven.map {
            ($0, Astro.house(sign: positions[$0]!.signIndex, ascendantSign: ascendantSign))
        })
        let occupied = Set(houses.values)
        let kendras: Set<Int> = [1, 4, 7, 10]
        let fullKendras = kendras.isSubset(of: occupied)
        let onlyKendras = occupied.isSubset(of: kendras)
        var result: [NatalYogaResult] = []

        func add(_ id: String, _ name: String, _ meaning: String,
                 _ present: Bool, planets: [String]? = nil, isBaseClassification: Bool = false) {
            guard present else { return }
            result.append(NatalYogaResult(id: id, name: name, meaning: meaning,
                planets: planets ?? seven, reference: "Lagna",
                category: isBaseClassification ? "Nabhasa · Sankhya" : "Nabhasa",
                isBaseClassification: isBaseClassification))
        }
        func occupants(_ house: Int) -> [String] { seven.filter { houses[$0] == house } }
        func all(_ house: Int, in nature: Set<String>) -> Bool {
            occupants(house).allSatisfy { nature.contains($0) }
        }
        func exactly(_ options: [[Int]]) -> Bool { options.contains { occupied == Set($0) } }
        func consecutive(_ start: Int, count: Int) -> [Int] {
            (0..<count).map { (start - 1 + $0) % 12 + 1 }
        }

        let signTypes = Set(seven.map { positions[$0]!.signIndex % 3 })
        add("rajju", "Rajju", "Kretanje i promjenjivost.", signTypes == [0])
        add("musala", "Musala", "Postojanost i ustrajnost.", signTypes == [1])
        add("nala", "Nala", "Prilagodljivost i raznolike vještine.", signTypes == [2])

        // Dala patterns constrain only the occupied angles. The remaining
        // planets can occupy other houses, unlike the Akriti angle patterns.
        let anglePlanets = seven.filter { kendras.contains(houses[$0]!) }
        let mala = occupied.intersection(kendras).count >= 3 && anglePlanets.allSatisfy { benefics.contains($0) }
        let sarpa = occupied.intersection(kendras).count >= 3 && anglePlanets.allSatisfy { malefics.contains($0) }
        add("mala_yoga", "Mala", "Podrška i ugodnije okolnosti.", mala, planets: anglePlanets)
        add("sarpa_yoga", "Sarpa", "Pritisak i zahtjevne okolnosti.", sarpa, planets: anglePlanets)

        let vajra = fullKendras && onlyKendras && all(1, in: benefics)
            && all(7, in: benefics) && all(4, in: malefics) && all(10, in: malefics)
        let yava = !vajra && fullKendras && onlyKendras && all(1, in: malefics)
            && all(7, in: malefics) && all(4, in: benefics) && all(10, in: benefics)
        add("vajra_yoga", "Vajra", "Hrabrost uz promjenjive okolnosti.", vajra)
        add("yava_yoga", "Yava", "Ustrajnost i postupno sazrijevanje.", yava)
        add("kamala_yoga", "Kamala", "Djelovanje i javna odgovornost.",
            fullKendras && onlyKendras && !vajra && !yava)
        add("gada_yoga", "Gada", "Znanje i materijalna sredstva.",
            exactly([[1, 4], [4, 7], [7, 10], [10, 1]]))
        add("sakata_yoga", "Sakata", "Naglašeni odnosi i obveze.", exactly([[1, 7]]))
        add("vihaga_yoga", "Vihaga", "Kretanje i promjenjivost.", exactly([[4, 10]]))

        add("sringataka_yoga", "Sringataka", "Stvaralaštvo i životni smjer.", exactly([[1, 5, 9]]))
        add("hala_yoga", "Hala", "Rad za životne potrebe.", exactly([[2, 6, 10], [3, 7, 11], [4, 8, 12]]))
        add("vapi_yoga", "Vapi", "Prikupljanje i čuvanje resursa.", exactly([[2, 5, 8, 11], [3, 6, 9, 12]]))
        add("yupa_yoga", "Yupa", "Posvećenost pravilima i vrijednostima.", exactly([consecutive(1, count: 4)]))
        add("sara_yoga", "Sara", "Oštro i disciplinirano djelovanje.", exactly([consecutive(4, count: 4)]))
        add("sakti_yoga", "Sakti", "Borba i usmjeravanje snage.", exactly([consecutive(7, count: 4)]))
        add("danda_yoga", "Danda", "Obveze i ograničenja.", exactly([consecutive(10, count: 4)]))

        let sevenPatterns: [(Int, String, String, String)] = [
            (1, "nauka_yoga", "Nauka", "Kretanje i brojne želje."),
            (4, "kuta_yoga", "Kuta", "Zaštićene ili zatvorenije okolnosti."),
            (7, "chatra_yoga", "Chatra", "Zaštita i pomaganje drugima."),
            (10, "chapa_yoga", "Chapa", "Kretanje i napetost ciljeva.")
        ]
        var namedSeven = false
        for (start, id, name, meaning) in sevenPatterns {
            let present = exactly([consecutive(start, count: 7)])
            add(id, name, meaning, present)
            namedSeven = namedSeven || present
        }
        let unnamedSeven = !namedSeven && [2, 3, 5, 6, 8, 9, 11, 12]
            .contains { exactly([consecutive($0, count: 7)]) }
        add("ardhachandra_yoga", "Ardhachandra", "Organizacija i vodstvo.", unnamedSeven)
        add("chakra_yoga", "Chakra", "Autoritet i široko djelovanje.", exactly([[1, 3, 5, 7, 9, 11]]))
        add("samudra_yoga", "Samudra", "Resursi i stabilnost.", exactly([[2, 4, 6, 8, 10, 12]]))

        // Exactly one Sankhya row is a base occupancy classification, not a
        // rare additional attainment. Preserve the Python formation flags;
        // the summary can distinguish these through sankhyaIDs.
        let sankhya: [(String, String, String)] = [
            ("gola_yoga", "Gola", "Naglašeno jedno životno područje."),
            ("yuga_yoga", "Yuga", "Usmjerenost na dva područja."),
            ("sula_yoga", "Sula", "Intenzivna usmjerenost interesa."),
            ("kedara_yoga", "Kedara", "Praktičan rad i izgradnja."),
            ("pasha_yoga", "Pasha", "Obveze i povezani interesi."),
            ("dama_yoga", "Dama", "Raznolike aktivnosti i resursi."),
            ("vina_yoga", "Vina", "Raznolike sposobnosti i sklad.")
        ]
        let base = sankhya[occupied.count - 1]
        add(base.0, base.1, base.2, result.isEmpty, isBaseClassification: true)
        return result
    }
}
