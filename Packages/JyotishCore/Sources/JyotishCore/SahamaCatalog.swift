import Foundation

public enum SahamaCategory: String, Codable, CaseIterable, Sendable {
    case classical
    public var label: String { "Klasične" }
}

public enum SahamaSymbolism: String, Codable, Sendable {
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

public struct SahamaDefinition: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let sanskritName: String
    public let aliases: [String]
    /// Exactly two Croatian words, displayed beside the name in the same column.
    public let croatianMeaning: String
    public let category: SahamaCategory
    public let symbolism: SahamaSymbolism
    public let sourceReferences: [SahamaSourceReference]
    public init(id: String, sanskritName: String, aliases: [String], croatianMeaning: String,
                category: SahamaCategory, symbolism: SahamaSymbolism,
                sourceReferences: [SahamaSourceReference]) {
        self.id = id; self.sanskritName = sanskritName; self.aliases = aliases
        self.croatianMeaning = croatianMeaning; self.category = category; self.symbolism = symbolism
        self.sourceReferences = sourceReferences
    }
    public var displayName: String { "\(sanskritName) – \(croatianMeaning)" }
}

public enum SahamaCatalog {
    public static let catalogueSource = SahamaSourceReference(
        id: "hayanaratna-4.1", chapter: "4.1", passage: "Saṃjñātantra 3.1–4 i dodatni popis", pages: "355–357",
        note: "Nazivi imaju tradicionalnu višeznačnost; hrvatska je oznaka sažetak u dvije riječi, bez interpretacije.")
    public static let meaningSource = SahamaSourceReference(
        id: "hayanaratna-4.7-meanings", chapter: "4.7", passage: "Saṃjñātantra 3.56–61", pages: "419–421")

    public static let classical: [SahamaDefinition] = {
        // Hāyanaratna 4.1 explicitly enumerates all seventy-five. The order of
        // some items changes in 4.3; formulas are bound by name, never ordinal.
        let rows: [(String, String, [String], SahamaSymbolism)] = [
            ("Punya", "Životna sreća", ["Puṇya"], .desirable),
            ("Guru", "Duhovni učitelj", [], .contextual),
            ("Vidya", "Stjecanje znanja", ["Jnana", "Jñāna", "Vidyā"], .desirable),
            ("Yashas", "Javni ugled", ["Yasha", "Yasa", "Yaśas"], .desirable),
            ("Mitra", "Prijateljske veze", [], .desirable),
            ("Mahatmya", "Duhovna veličina", ["Māhātmya"], .desirable),
            ("Asha", "Životne nade", ["Āśā"], .desirable),
            ("Samarthata", "Tjelesna snaga", ["Samartha", "Sāmarthya"], .desirable),
            ("Bhratri", "Bratski odnosi", ["Bhratru", "Bhrātṛ"], .neutral),
            ("Gaurava", "Društveno poštovanje", [], .desirable),
            ("Rajya", "Državna vlast", ["Raja", "Rājya"], .contextual),
            ("Pitri", "Očinska uloga", ["Pitru", "Pitṛ"], .neutral),
            ("Matri", "Majčinska uloga", ["Matru", "Mātṛ"], .neutral),
            ("Suta", "Vlastita djeca", ["Putra"], .neutral),
            ("Jivita", "Trajanje života", ["Jeeva", "Jīva", "Jīvita"], .contextual),
            ("Jala", "Tjelesni sjaj", [], .neutral),
            ("Karma", "Životno djelovanje", [], .contextual),
            ("Roga", "Tjelesna bolest", [], .undesirable),
            ("Manmatha", "Ljubavna želja", [], .contextual),
            ("Kali", "Međuljudski sukobi", [], .undesirable),
            ("Kshama", "Strpljivo podnošenje", ["Kṣamā"], .desirable),
            ("Shastra", "Sveto učenje", ["Sastra", "Śāstra"], .desirable),
            ("Bandhu", "Rodbinske veze", [], .neutral),
            ("Bandaka", "Podložnost drugima", [], .contextual),
            ("Mrityu", "Završetak života", ["Mṛtyu"], .undesirable),
            ("Paradesa", "Strane zemlje", ["Desantara", "Marga", "Paradeśa"], .contextual),
            ("Artha", "Materijalno bogatstvo", [], .desirable),
            ("Anyadara", "Tuđe supruge", ["Anyadāra"], .undesirable),
            ("Anyakarma", "Ropska služba", [], .contextual),
            ("Vanij", "Trgovački poslovi", ["Vanik", "Vanijya", "Vaṇij"], .contextual),
            ("Karyasiddhi", "Uspjeh pothvata", ["Kāryasiddhi"], .desirable),
            ("Vivaha", "Bračno zajedništvo", ["Stri", "Vivāha"], .contextual),
            ("Prasuti", "Rođenje djeteta", ["Prasūti"], .contextual),
            ("Santapa", "Duševna tjeskoba", ["Saṃtāpa"], .undesirable),
            ("Shraddha", "Vjerska predanost", ["Sraddha", "Śraddhā"], .desirable),
            ("Preeti", "Ljubavna privrženost", ["Priti", "Prīti"], .desirable),
            ("Bala", "Vojna snaga", [], .contextual),
            ("Deha", "Tjelesno stanje", [], .neutral),
            ("Jadya", "Umna smetenost", ["Jāḍya"], .undesirable),
            ("Vyapara", "Poslovna djelatnost", ["Vyāpāra"], .contextual),
            ("Paniyapatana", "Vodene opasnosti", ["Paniyapata", "Pānīyapāta"], .undesirable),
            ("Ripu", "Neprijateljski odnosi", [], .undesirable),
            ("Shaurya", "Osobna hrabrost", ["Śaurya"], .desirable),
            ("Upaya", "Raspoloživa sredstva", ["Upāya"], .contextual),
            ("Daridra", "Materijalna oskudica", [], .undesirable),
            ("Guruta", "Pokrajinska vlast", ["Gurutā"], .desirable),
            ("Jalapatha", "Vodena putovanja", ["Jaladhvan", "Jalapātha"], .contextual),
            ("Bandhana", "Gubitak slobode", [], .undesirable),
            ("Duhitri", "Vlastite kćeri", ["Kanya", "Duhitṛ"], .neutral),
            ("Ashva", "Posjedovanje konja", ["Aśva"], .neutral),
            ("Bharya", "Vlastita supruga", ["Jaya", "Bhāryā"], .neutral),
            ("Bandhamoksha", "Vraćanje slobode", ["Moksha", "Bandhamokṣa"], .desirable),
            ("Duhkha", "Osobna patnja", ["Asukha", "Duḥkha"], .undesirable),
            ("Pitrivya", "Očev brat", ["Pitṛvya"], .neutral),
            ("Klesha", "Životne tegobe", ["Kleśa"], .undesirable),
            ("Gamagama", "Putna kretanja", ["Gamāgama"], .contextual),
            ("Gaja", "Posjedovanje slonova", [], .neutral),
            ("Sanmati", "Ispravno rasuđivanje", ["Sammati", "Sumahati", "Sanmati"], .desirable),
            ("Ghata", "Nasilno usmrćivanje", ["Ghāta"], .undesirable),
            ("Ushtra", "Posjedovanje deva", ["Uṣṭra"], .neutral),
            ("Chatushpada", "Četveronožne životinje", ["Catuṣpada"], .neutral),
            ("Vyasana", "Štetne navike", [], .undesirable),
            ("Krishi", "Obrada zemlje", ["Kṛṣi"], .contextual),
            ("Drishti", "Vidna sposobnost", ["Dṛṣṭi"], .neutral),
            ("Akhetaka", "Lovački pothvati", ["Ākheṭaka"], .contextual),
            ("Bhritya", "Kućna posluga", ["Bhṛtya"], .contextual),
            ("Anga", "Udovi tijela", ["Aṅga"], .neutral),
            ("Prapti", "Stjecanje dobara", ["Prāpti"], .desirable),
            ("Nidhi", "Skriveno blago", [], .desirable),
            ("Jnati", "Obiteljski srodnici", ["Jñāti"], .neutral),
            ("Rina", "Financijski dugovi", ["Ṛṇa"], .undesirable),
            ("Buddhi", "Razumsko shvaćanje", [], .desirable),
            ("Garbha", "Začeće djeteta", ["Adhana", "Ādhāna"], .contextual),
            ("Dhairya", "Unutarnja mudrost", [], .desirable),
            ("Satya", "Govorna istinitost", [], .desirable)
        ]
        return rows.map { row in
            SahamaDefinition(id: row.0, sanskritName: row.0, aliases: row.2,
                croatianMeaning: row.1, category: .classical, symbolism: row.3,
                sourceReferences: [catalogueSource, meaningSource])
        }
    }()

    public static let definitions = classical
    public static let all = definitions

    public static func definition(id: String) -> SahamaDefinition? {
        definitions.first { $0.id == id || $0.aliases.contains(id) }
    }
}
