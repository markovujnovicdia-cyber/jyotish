import Foundation

public enum SahamaCategory: String, Codable, CaseIterable, Sendable {
    case classical, derived
    public var label: String { self == .classical ? "Klasične" : "Izvedene" }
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
    /// A single Croatian word, displayed in the name column, never a separate column.
    public let croatianMeaning: String
    public let category: SahamaCategory
    public let symbolism: SahamaSymbolism
    public let sourceReferences: [SahamaSourceReference]
    public let baseSahamaID: String?
    public let relativeHouse: Int?
    public init(id: String, sanskritName: String, aliases: [String], croatianMeaning: String,
                category: SahamaCategory, symbolism: SahamaSymbolism,
                sourceReferences: [SahamaSourceReference], baseSahamaID: String? = nil,
                relativeHouse: Int? = nil) {
        self.id = id; self.sanskritName = sanskritName; self.aliases = aliases
        self.croatianMeaning = croatianMeaning; self.category = category; self.symbolism = symbolism
        self.sourceReferences = sourceReferences; self.baseSahamaID = baseSahamaID
        self.relativeHouse = relativeHouse
    }
    public var displayName: String { "\(sanskritName) – \(croatianMeaning)" }
}

public enum SahamaCatalog {
    public static let catalogueSource = SahamaSourceReference(
        id: "hayanaratna-4.1", chapter: "4.1", passage: "Saṃjñātantra 3.1–4 i dodatni popis", pages: "355–357",
        note: "Nazivi imaju tradicionalnu višeznačnost; hrvatska je oznaka jednorječni sažetak, bez interpretacije.")
    public static let familySource = SahamaSourceReference(
        id: "hayanaratna-4.5-family", chapter: "4.5", passage: "Tājikamuktāvali 33–34", pages: "391–395")
    public static let meaningSource = SahamaSourceReference(
        id: "hayanaratna-4.7-meanings", chapter: "4.7", passage: "Saṃjñātantra 3.56–61", pages: "419–421")

    public static let classical: [SahamaDefinition] = {
        // Hāyanaratna 4.1 explicitly enumerates all seventy-five. The order of
        // some items changes in 4.3; formulas are bound by name, never ordinal.
        let rows: [(String, String, [String], SahamaSymbolism)] = [
            ("Punya", "Sreća", ["Puṇya"], .desirable),
            ("Guru", "Učitelj", [], .contextual),
            ("Vidya", "Znanje", ["Jnana", "Jñāna", "Vidyā"], .desirable),
            ("Yashas", "Ugled", ["Yasha", "Yasa", "Yaśas"], .desirable),
            ("Mitra", "Prijateljstvo", [], .desirable),
            ("Mahatmya", "Veličina", ["Māhātmya"], .desirable),
            ("Asha", "Nada", ["Āśā"], .desirable),
            ("Samarthata", "Snaga", ["Samartha", "Sāmarthya"], .desirable),
            ("Bhratri", "Braća", ["Bhratru", "Bhrātṛ"], .neutral),
            ("Gaurava", "Poštovanje", [], .desirable),
            ("Rajya", "Vlast", ["Raja", "Rājya"], .contextual),
            ("Pitri", "Otac", ["Pitru", "Pitṛ"], .neutral),
            ("Matri", "Majka", ["Matru", "Mātṛ"], .neutral),
            ("Suta", "Djeca", ["Putra"], .neutral),
            ("Jivita", "Život", ["Jeeva", "Jīva", "Jīvita"], .contextual),
            ("Jala", "Sjaj", [], .neutral),
            ("Karma", "Rad", [], .contextual),
            ("Roga", "Bolest", [], .undesirable),
            ("Manmatha", "Želja", [], .contextual),
            ("Kali", "Sukob", [], .undesirable),
            ("Kshama", "Strpljenje", ["Kṣamā"], .desirable),
            ("Shastra", "Nauk", ["Sastra", "Śāstra"], .desirable),
            ("Bandhu", "Rodbina", [], .neutral),
            ("Bandaka", "Ovisnost", [], .contextual),
            ("Mrityu", "Smrt", ["Mṛtyu"], .undesirable),
            ("Paradesa", "Inozemstvo", ["Desantara", "Marga", "Paradeśa"], .contextual),
            ("Artha", "Bogatstvo", [], .desirable),
            ("Anyadara", "Preljub", ["Anyadāra"], .undesirable),
            ("Anyakarma", "Ropstvo", [], .contextual),
            ("Vanij", "Trgovina", ["Vanik", "Vanijya", "Vaṇij"], .contextual),
            ("Karyasiddhi", "Uspjeh", ["Kāryasiddhi"], .desirable),
            ("Vivaha", "Brak", ["Stri", "Vivāha"], .contextual),
            ("Prasuti", "Rođenje", ["Prasūti"], .contextual),
            ("Santapa", "Tjeskoba", ["Saṃtāpa"], .undesirable),
            ("Shraddha", "Vjera", ["Sraddha", "Śraddhā"], .desirable),
            ("Preeti", "Ljubav", ["Priti", "Prīti"], .desirable),
            ("Bala", "Vojska", [], .contextual),
            ("Deha", "Tijelo", [], .neutral),
            ("Jadya", "Smetenost", ["Jāḍya"], .undesirable),
            ("Vyapara", "Poslovanje", ["Vyāpāra"], .contextual),
            ("Paniyapatana", "Utapanje", ["Paniyapata", "Pānīyapāta"], .undesirable),
            ("Ripu", "Neprijatelji", [], .undesirable),
            ("Shaurya", "Junaštvo", ["Śaurya"], .desirable),
            ("Upaya", "Sredstva", ["Upāya"], .contextual),
            ("Daridra", "Siromaštvo", [], .undesirable),
            ("Guruta", "Namjesništvo", ["Gurutā"], .desirable),
            ("Jalapatha", "Plovidba", ["Jaladhvan", "Jalapātha"], .contextual),
            ("Bandhana", "Zatočeništvo", [], .undesirable),
            ("Duhitri", "Kćeri", ["Kanya", "Duhitṛ"], .neutral),
            ("Ashva", "Konji", ["Aśva"], .neutral),
            ("Bharya", "Supruga", ["Jaya", "Bhāryā"], .neutral),
            ("Bandhamoksha", "Oslobođenje", ["Moksha", "Bandhamokṣa"], .desirable),
            ("Duhkha", "Patnja", ["Asukha", "Duḥkha"], .undesirable),
            ("Pitrivya", "Stric", ["Pitṛvya"], .neutral),
            ("Klesha", "Tegobe", ["Kleśa"], .undesirable),
            ("Gamagama", "Putovanje", ["Gamāgama"], .contextual),
            ("Gaja", "Slonovi", [], .neutral),
            ("Sanmati", "Razboritost", ["Sammati", "Sumahati", "Sanmati"], .desirable),
            ("Ghata", "Ubijanje", ["Ghāta"], .undesirable),
            ("Ushtra", "Deve", ["Uṣṭra"], .neutral),
            ("Chatushpada", "Četveronošci", ["Catuṣpada"], .neutral),
            ("Vyasana", "Porok", [], .undesirable),
            ("Krishi", "Poljodjelstvo", ["Kṛṣi"], .contextual),
            ("Drishti", "Vid", ["Dṛṣṭi"], .neutral),
            ("Akhetaka", "Lov", ["Ākheṭaka"], .contextual),
            ("Bhritya", "Sluge", ["Bhṛtya"], .contextual),
            ("Anga", "Tijelo", ["Aṅga"], .neutral),
            ("Prapti", "Dobitak", ["Prāpti"], .desirable),
            ("Nidhi", "Blago", [], .desirable),
            ("Jnati", "Srodnici", ["Jñāti"], .neutral),
            ("Rina", "Dugovi", ["Ṛṇa"], .undesirable),
            ("Buddhi", "Razum", [], .desirable),
            ("Garbha", "Trudnoća", ["Adhana", "Ādhāna"], .contextual),
            ("Dhairya", "Mudrost", [], .desirable),
            ("Satya", "Istina", [], .desirable)
        ]
        return rows.map { row in
            SahamaDefinition(id: row.0, sanskritName: row.0, aliases: row.2,
                croatianMeaning: row.1, category: .classical, symbolism: row.3,
                sourceReferences: [catalogueSource, meaningSource])
        }
    }()

    /// Four explicit kinship derivations, each retaining the meaning and
    /// identity of all seventy-five base lots. General rebasing is also public
    /// in SahamaCalculator; no planetary formula is invented from corrupt prose.
    public static let derived: [SahamaDefinition] = {
        let families = [("Pitri", 9), ("Matri", 4), ("Bhratri", 3), ("Bharya", 7)]
        var rows: [SahamaDefinition] = families.flatMap { family in
            classical.map { base in
                SahamaDefinition(id: "derived.house\(family.1).\(base.id)",
                    sanskritName: "\(base.sanskritName)-\(family.0)", aliases: [],
                    croatianMeaning: base.croatianMeaning, category: .derived,
                    symbolism: base.symbolism, sourceReferences: [familySource],
                    baseSahamaID: base.id, relativeHouse: family.1)
            }
        }
        // Existing app identity remains visible even though Prapti shares its
        // formula. It is not silently discarded as a duplicate.
        rows.append(SahamaDefinition(id: "Labha", sanskritName: "Labha", aliases: ["Lābha"],
            croatianMeaning: "Dobitak", category: .derived, symbolism: .desirable,
            sourceReferences: [SahamaSourceReference(id:"hayanaratna-4.3-labha",author:"Hillāja, citira Balabhadra",
                chapter:"4.3",passage:"Hillājatājika; postojeći naziv Labha",pages:"387")]))
        return rows
    }()
    public static let definitions = classical + derived
    public static let all = definitions

    public static func definition(id: String) -> SahamaDefinition? {
        definitions.first { $0.id == id || $0.aliases.contains(id) }
    }
}
