import Foundation

public enum SahamaCorrection: String, Codable, Hashable, Sendable {
    case none, directedArc
}

/// Coordinates remain zodiacal longitudes. A house operand uses the supplied
/// house midpoint; its lord follows the app's unchanged Whole Sign lord policy.
public enum SahamaPoint: Codable, Hashable, Sendable {
    case ascendant, planet(String), house(Int), houseLord(Int), saham(String)
    case constant(Double), planetDispositor(String)
    var label: String {
        switch self {
        case .ascendant: return "Lagna"
        case .planet(let name): return name
        case .house(let n): return "Kuća \(n)"
        case .houseLord(let n): return "Vladar kuće \(n)"
        case .saham(let id): return id
        case .constant(let value): return "\(value)°"
        case .planetDispositor(let name): return "Dispozitor: \(name)"
        }
    }
}

public indirect enum SahamaExpression: Codable, Hashable, Sendable {
    case point(SahamaPoint)
    case arc(minuend: SahamaPoint, subtrahend: SahamaPoint, reference: SahamaPoint, correction: SahamaCorrection)
    case ifHouseLord(house: Int, planet: String, then: SahamaExpression, otherwise: SahamaExpression)
    case rebase(baseID: String, relativeHouse: Int)
    public var notation: String {
        switch self {
        case .point(let point): return point.label
        case .arc(let a, let b, let c, let correction):
            return "\(a.label) − \(b.label) + \(c.label)" + (correction == .directedArc ? " [+30° izvan luka]" : "")
        case .ifHouseLord(let house, let planet, let yes, let no):
            return "Vladar kuće \(house) = \(planet): \(yes.notation); inače \(no.notation)"
        case .rebase(let base, let house): return "\(base); Lagna = kuća \(house)"
        }
    }
    public var dependencies: [String] {
        switch self {
        case .point(.saham(let id)): return [id]
        case .point: return []
        case .arc(let a, let b, let c, _):
            return [a,b,c].compactMap { if case .saham(let id) = $0 { return id }; return nil }
        case .ifHouseLord(_, _, let yes, let no): return Array(Set(yes.dependencies + no.dependencies)).sorted()
        case .rebase(let base, _): return [base]
        }
    }
}

public struct SahamaFormula: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let sahamaID: String
    public let method: SahamaMethod
    public let dayExpression: SahamaExpression
    public let nightExpression: SahamaExpression
    public let verification: SahamaVerification
    public let sourceReferences: [SahamaSourceReference]
    public let note: String?
    public var dayFormula: String { dayExpression.notation }
    public var nightFormula: String { nightExpression.notation }
    public var dependencies: [String] {
        Array(Set(dayExpression.dependencies + nightExpression.dependencies)).sorted()
    }
}

public struct SahamaCalculation: Codable, Hashable, Sendable, Identifiable {
    public let definition: SahamaDefinition
    public let formula: SahamaFormula?
    public let longitude: Double?
    public let verification: SahamaVerification
    public let appliedCorrection: Double
    public let dependencies: [String]
    public let error: String?
    public let sourceReferences: [SahamaSourceReference]
    public var id: String { definition.id }
    public var available: Bool { longitude != nil }
    public var permitsStrictAssessment: Bool { longitude != nil && verification.permitsStrictAssessment }
}

/// One canonical Balabhadra calculation per name. The old Sahams.calculate API
/// is preserved unchanged; no silent conversion of saved charts occurs here.
public enum SahamaCalculator {
    private static let asc = SahamaPoint.ascendant
    private static func p(_ name: String) -> SahamaPoint { .planet(name) }
    private static func s(_ name: String) -> SahamaPoint { .saham(name) }
    private static func arc(_ a: SahamaPoint, _ b: SahamaPoint, _ c: SahamaPoint = .ascendant) -> SahamaExpression {
        .arc(minuend: a, subtrahend: b, reference: c, correction: .directedArc)
    }
    private static func reference(_ passage: String, _ pages: String, author: String = "Nīlakaṇṭha, citira Balabhadra", note: String? = nil) -> SahamaSourceReference {
        SahamaSourceReference(id: "hayanaratna-4.3-" + passage.replacingOccurrences(of: " ", with: "-"),
            author: author, chapter: "4.3", passage: passage, pages: pages, note: note)
    }

    public static let canonicalFormulas: [String: SahamaFormula] = {
        var values: [String: SahamaFormula] = [:]
        func add(_ id: String, _ day: SahamaExpression, _ night: SahamaExpression? = nil,
                 source: SahamaSourceReference, note: String? = nil, verification: SahamaVerification = .verified) {
            values[id] = SahamaFormula(id: "balabhadra." + id, sahamaID: id, method: .balabhadra,
                dayExpression: day, nightExpression: night ?? day, verification: verification,
                sourceReferences: [source], note: note)
        }
        func reversible(_ id: String, _ a: SahamaPoint, _ b: SahamaPoint,
                        _ c: SahamaPoint = .ascendant, source: SahamaSourceReference) {
            add(id, arc(a,b,c), arc(b,a,c), source: source)
        }
        let punya = SahamaSourceReference(id: "hayanaratna-4.2-punya", chapter: "4.2", passage: "Saṃjñātantra 3.5; Balabhadrin komentar", pages: "357–371")
        reversible("Punya", p("Mjesec"), p("Sunce"), source: punya)
        let st6 = reference("Saṃjñātantra 3.6", "373")
        for id in ["Guru", "Vidya"] { reversible(id, p("Sunce"), p("Mjesec"), source: st6) }
        reversible("Yashas", p("Jupiter"), s("Punya"), source: st6)
        reversible("Mitra", s("Guru"), s("Punya"), p("Venera"), source: reference("Saṃjñātantra 3.7", "373"))
        let st8 = reference("Saṃjñātantra 3.8", "373")
        reversible("Mahatmya", s("Punya"), p("Mars"), source: st8)
        reversible("Asha", p("Saturn"), p("Venera"), source: st8)
        let st9 = reference("Saṃjñātantra 3.9; Tājikaśāstra", "375–377")
        let specialAbility = arc(p("Jupiter"), p("Mars"))
        add("Samarthata", .ifHouseLord(house: 1, planet: "Mars", then: specialAbility,
                otherwise: arc(p("Mars"), .houseLord(1))),
            .ifHouseLord(house: 1, planet: "Mars", then: specialAbility,
                otherwise: arc(.houseLord(1), p("Mars"))), source: st9,
            note: "Mars kao lagneša: Jupiter − Mars u obje sekte, prema Balabhadrinu izričitom komentaru na str. 375; citat Muktāvali na str. 377 glasi obrnuto.")
        add("Bhratri", arc(p("Jupiter"),p("Saturn")), source: st9)
        let st10 = reference("Saṃjñātantra 3.10", "377")
        add("Gaurava", arc(p("Jupiter"),p("Mjesec"),p("Sunce")),
            arc(p("Jupiter"),p("Sunce"),p("Mjesec")), source: st10)
        for id in ["Rajya", "Pitri"] { reversible(id,p("Saturn"),p("Sunce"),source:st10) }
        let st11 = reference("Saṃjñātantra 3.11", "377")
        reversible("Matri",p("Mjesec"),p("Venera"),source:st11)
        add("Suta",arc(p("Jupiter"),p("Mjesec")),source:st11)
        reversible("Jivita",p("Saturn"),p("Jupiter"),source:st11)
        add("Jala",.point(s("Matri")),source:st11)
        let st12 = reference("Saṃjñātantra 3.12", "379")
        reversible("Karma",p("Mars"),p("Merkur"),source:st12)
        add("Roga",arc(asc,p("Mjesec")),source:st12)
        let specialDesire = arc(p("Sunce"),p("Mjesec"))
        add("Manmatha",.ifHouseLord(house:1,planet:"Mjesec",then:specialDesire,otherwise:arc(p("Mjesec"),.houseLord(1))),
            .ifHouseLord(house:1,planet:"Mjesec",then:specialDesire,otherwise:arc(.houseLord(1),p("Mjesec"))),source:st12)
        let st13 = reference("Saṃjñātantra 3.13", "379")
        for id in ["Kali","Kshama"] { reversible(id,p("Jupiter"),p("Mars"),source:st13) }
        reversible("Shastra",p("Jupiter"),p("Saturn"),p("Merkur"),source:st13)
        let st14 = reference("Saṃjñātantra 3.14", "379",note:"U komentaru je ponovljeno 'by night' gdje pravilo stiha zahtijeva dnevnu inverziju Bandake; slijedi se citirani stih.")
        add("Bandhu",arc(p("Merkur"),p("Mjesec")),source:st14)
        reversible("Bandaka",p("Mjesec"),p("Merkur"),source:st14)
        add("Mrityu",arc(.house(8),p("Mjesec"),p("Saturn")),source:st14)
        let st15 = reference("Saṃjñātantra 3.15; Tājikaśāstra", "379–381")
        add("Paradesa",arc(.house(9),.houseLord(9)),source:st15)
        add("Artha",arc(.house(2),.houseLord(2)),source:st15)
        let st16 = reference("Saṃjñātantra 3.16", "381")
        add("Anyadara",arc(p("Venera"),p("Sunce")),source:st16)
        reversible("Anyakarma",p("Mjesec"),p("Saturn"),source:st16)
        add("Vanij",arc(p("Mjesec"),p("Merkur")),source:st16)
        let st17 = reference("Saṃjñātantra 3.17", "381")
        add("Karyasiddhi",arc(p("Saturn"),p("Sunce"),.planetDispositor("Sunce")),
            arc(p("Saturn"),p("Mjesec"),.planetDispositor("Mjesec")),source:st17)
        add("Vivaha",arc(p("Venera"),p("Saturn")),source:st17)
        let st18 = reference("Saṃjñātantra 3.18; Tājikaśāstra", "381–383")
        reversible("Prasuti",p("Jupiter"),p("Merkur"),source:st18)
        add("Santapa",arc(p("Saturn"),p("Mjesec"),.house(6)),source:st18)
        let st19 = reference("Saṃjñātantra 3.19–22", "383")
        add("Shraddha",arc(p("Venera"),p("Mars")),source:st19)
        add("Preeti",arc(s("Vidya"),s("Punya")),source:st19)
        for id in ["Bala","Deha"] { add(id,.point(s("Yashas")),source:st19) }
        reversible("Jadya",p("Mars"),p("Saturn"),p("Merkur"),source:st19)
        add("Vyapara",arc(p("Mars"),p("Merkur")),source:st19)
        reversible("Paniyapatana",p("Saturn"),p("Mjesec"),source:st19)
        reversible("Ripu",p("Mars"),p("Saturn"),source:st19)
        reversible("Shaurya",s("Punya"),p("Mars"),source:st19)
        reversible("Upaya",p("Sunce"),p("Jupiter"),source:st19)
        add("Daridra",arc(s("Punya"),p("Merkur"),p("Merkur")),
            arc(p("Merkur"),s("Punya"),p("Merkur")),source:st19,
            note:"Dnevna aritmetika se poništava, ali tradicionalna korekcija luka ostaje zasebno evidentirana.")
        add("Guruta",arc(.constant(10),p("Sunce")),arc(.constant(33),p("Mjesec")),
            source:reference("Saṃjñātantra 3.22", "383"))
        let st23 = reference("Saṃjñātantra 3.23–24", "385")
        reversible("Jalapatha",.constant(105),p("Saturn"),source:st23)
        reversible("Bandhana",s("Punya"),p("Saturn"),source:st23)
        add("Duhitri",arc(p("Venera"),p("Mjesec")),source:st23)
        reversible("Ashva",s("Punya"),p("Sunce"),.house(11),source:st23)
        let yadava = reference("Tājikayogasudhānidhi 11.26–31", "385–387",author:"Yādava, citira Balabhadra")
        add("Bharya",.ifHouseLord(house:7,planet:"Venera",
            then:arc(.planetDispositor("Mjesec"),p("Venera"),.house(7)),
            otherwise:arc(.houseLord(7),p("Venera"),.house(7))),source:yadava)
        add("Bandhamoksha",arc(p("Saturn"),s("Punya"),p("Saturn")),source:yadava)
        add("Duhkha",arc(s("Punya"),p("Jupiter"),p("Mars")),source:yadava)
        reversible("Anga",p("Mars"),p("Saturn"),source:yadava)
        reversible("Klesha",p("Mjesec"),p("Mars"),p("Sunce"),source:yadava)
        add("Gamagama",arc(p("Sunce"),p("Saturn")),arc(p("Saturn"),p("Sunce")),source:yadava,
            note:"Tājikayogasudhānidhi 11.28: tathaiva preuzima dnevno/noćnu zamjenu prethodnog stiha; izabrano je ovo jedno čitanje sanskrtskog konteksta.",
            verification:.documentedVariant)
        add("Gaja",arc(p("Mjesec"),p("Jupiter")),source:yadava)
        reversible("Sanmati",p("Jupiter"),p("Sunce"),source:yadava)
        add("Ghata",arc(p("Jupiter"),s("Punya")),source:yadava)
        // The verse names Capricorn. Use its beginning as one canonical
        // reading, with the editor's alternative retained as provenance only.
        let camel = arc(.constant(270),p("Mars"))
        values["Ushtra"] = SahamaFormula(id:"balabhadra.Ushtra",sahamaID:"Ushtra",method:.balabhadra,
            dayExpression:camel,nightExpression:camel,verification:.documentedVariant,
            sourceReferences:[yadava],note:"Jarac se uzima od početka znaka (270°); Ganstenova bilješka 33, str. 385, dopušta i 28° Jarca. Ta se alternativa ne nudi kao drugi model.")
        reversible("Chatushpada",.house(12),s("Ripu"),source:yadava)
        add("Vyasana",arc(asc,p("Saturn")),source:yadava)
        add("Krishi",arc(p("Mars"),p("Saturn")),source:yadava)
        reversible("Drishti",p("Mjesec"),p("Sunce"),source:yadava)
        let tm30 = reference("Tājikamuktāvali 30–32", "387",author:"Tājikamuktāvali, citira Balabhadra")
        // The global night reversal at the quotation's end applies to the
        // four preceding formulas, not the following Hillāja formulas.
        reversible("Pitrivya",p("Sunce"),p("Saturn"),
            source:reference("Tājikamuktāvali 30: sūrye mandaviśuddhe", "386–387",author:"Tājikamuktāvali, citira Balabhadra",
                note:"Slijedi sanskrtski stih: Saturn se oduzima od Sunca. Engleski prijevod na str. 387 navodi suprotan redoslijed; ne nudi se drugi računalni model."))
        reversible("Akhetaka",.house(6),.houseLord(6),.house(12),source:tm30)
        reversible("Bhritya",p("Mjesec"),p("Merkur"),source:tm30)
        reversible("Buddhi",p("Jupiter"),p("Sunce"),source:tm30)
        let hillaja = reference("Hillājatājika", "387",author:"Hillāja, citira Balabhadra")
        add("Prapti",arc(.house(11),.houseLord(11)),source:hillaja)
        add("Nidhi",arc(asc,.houseLord(4)),source:hillaja)
        add("Dhairya",.point(s("Mahatmya")),source:hillaja)
        add("Jnati",.point(s("Vidya")),source:hillaja)
        add("Rina",arc(p("Saturn"),p("Venera")),source:hillaja)
        add("Garbha",arc(.houseLord(5),asc,.house(5)),source:hillaja)
        add("Satya",arc(p("Mjesec"),p("Merkur")),source:hillaja)
        add("Labha",arc(.house(11),.houseLord(11)),source:hillaja,
            note:"Zadržan postojeći identitet aplikacije; Prapti ima jednaku formulu.")
        for definition in SahamaCatalog.derived where definition.baseSahamaID != nil {
            let expression = SahamaExpression.rebase(baseID:definition.baseSahamaID!,relativeHouse:definition.relativeHouse!)
            let base=values[definition.baseSahamaID!]!
            values[definition.id]=SahamaFormula(id:"balabhadra."+definition.id,sahamaID:definition.id,method:.balabhadra,
                dayExpression:expression,nightExpression:expression,verification:base.verification,
                sourceReferences:[SahamaCatalog.familySource]+base.sourceReferences,note:base.note)
        }
        return values
    }()

    /// Only one canonical formula is available to the app. Alternative textual
    /// readings remain bibliography, not switchable user-facing models.
    public static func formulas(for id: String, method: SahamaMethod = .balabhadra) -> [SahamaFormula] {
        guard method == .balabhadra, let canonical = SahamaCatalog.definition(id:id)?.id,
              let formula = canonicalFormulas[canonical] else { return [] }
        return [formula]
    }

    public static func calculate(context: SahamaChartContext, method: SahamaMethod = .balabhadra,
                                 includeDerived: Bool = false) -> [SahamaCalculation] {
        let solver = Solver(context:context,method:method)
        return (includeDerived ? SahamaCatalog.definitions : SahamaCatalog.classical).map { solver.solve($0.id) }
    }
    public static func calculate(id: String, context: SahamaChartContext,
                                 method: SahamaMethod = .balabhadra) -> SahamaCalculation {
        Solver(context:context,method:method).solve(id)
    }
    public static func calculateDerived(baseID: String, relativeHouse: Int,
                                        context: SahamaChartContext) -> SahamaCalculation {
        let id = "derived.house\(relativeHouse).\(SahamaCatalog.definition(id:baseID)?.id ?? baseID)"
        if SahamaCatalog.definition(id:id) != nil { return calculate(id:id,context:context) }
        let original = SahamaCatalog.definition(id:baseID)
        let definition = SahamaDefinition(id:id,sanskritName:"\(baseID)-Bhava\(relativeHouse)",aliases:[],
            croatianMeaning:original?.croatianMeaning ?? "Sahama",category:.derived,
            symbolism:original?.symbolism ?? .contextual,sourceReferences:[SahamaCatalog.familySource],
            baseSahamaID:original?.id,relativeHouse:relativeHouse)
        return Solver(context:context,method:.balabhadra).solveDerived(definition)
    }

    private enum Failure: Error {
        case unavailable(String)
        var message: String { switch self { case .unavailable(let value): return value } }
    }
    private final class Solver {
        let context: SahamaChartContext
        let method: SahamaMethod
        var cache: [String:SahamaCalculation] = [:]
        var visiting = Set<String>()
        init(context: SahamaChartContext, method: SahamaMethod) { self.context=context; self.method=method }
        func solve(_ requested: String) -> SahamaCalculation {
            guard let definition=SahamaCatalog.definition(id:requested) else {
                let unknown=SahamaDefinition(id:requested,sanskritName:requested,aliases:[],croatianMeaning:"Sahama",
                    category:.derived,symbolism:.contextual,sourceReferences:[])
                return failed(unknown,"Nepoznata sahama.")
            }
            let id=definition.id
            if let result=cache[id] { return result }
            guard !visiting.contains(id) else { return failed(definition,"Kružna ovisnost: \(id).") }
            visiting.insert(id); defer { visiting.remove(id) }
            if method == .compatibility { return compatibility(definition) }
            guard method == .balabhadra else { return failed(definition,"Aktivna je jedinstvena Balabhadrina metoda.") }
            guard let formula=canonicalFormulas[id] else {
                return failed(definition,id == "Ushtra" ? "Nerazjašnjen referentni stupanj Jarca (Hāyanaratna 4.3, str. 385, bilj. 33)." : "Formula nije verificirana.")
            }
            do {
                let expression=context.isDay ? formula.dayExpression : formula.nightExpression
                let (longitude,correction)=try evaluate(expression)
                guard longitude.isFinite else { throw Failure.unavailable("Longituda nije konačan broj.") }
                let result=SahamaCalculation(definition:definition,formula:formula,longitude:Astro.normalize(longitude),
                    verification:formula.verification,appliedCorrection:correction,dependencies:expression.dependencies,
                    error:nil,sourceReferences:formula.sourceReferences)
                cache[id]=result; return result
            } catch {
                return failed(definition,(error as? Failure)?.message ?? error.localizedDescription,formula:formula)
            }
        }
        func solveDerived(_ definition: SahamaDefinition) -> SahamaCalculation {
            guard let base=definition.baseSahamaID,let house=definition.relativeHouse else { return failed(definition,"Nedostaje osnovna sahama.") }
            do {
                let (longitude,correction)=try rebase(baseID:base,relativeHouse:house)
                let verification=canonicalFormulas[base]?.verification ?? .unverified
                let e=SahamaExpression.rebase(baseID:base,relativeHouse:house)
                let formula=SahamaFormula(id:"balabhadra."+definition.id,sahamaID:definition.id,method:.balabhadra,
                    dayExpression:e,nightExpression:e,verification:verification,sourceReferences:[SahamaCatalog.familySource],note:nil)
                return SahamaCalculation(definition:definition,formula:formula,longitude:longitude,verification:verification,
                    appliedCorrection:correction,dependencies:[base],error:nil,sourceReferences:formula.sourceReferences)
            } catch { return failed(definition,(error as? Failure)?.message ?? error.localizedDescription) }
        }
        func failed(_ definition: SahamaDefinition,_ error: String,formula: SahamaFormula?=nil) -> SahamaCalculation {
            let result=SahamaCalculation(definition:definition,formula:formula,longitude:nil,verification:.unverified,
                appliedCorrection:0,dependencies:formula?.dependencies ?? [],error:error,
                sourceReferences:formula?.sourceReferences ?? definition.sourceReferences)
            cache[definition.id]=result; return result
        }
        func compatibility(_ definition: SahamaDefinition) -> SahamaCalculation {
            let oldID: String
            switch definition.id {
            case "Yashas":oldID="Yasha"
            case "Suta":oldID="Putra"
            case "Shastra":oldID="Sastra"
            case "Shraddha":oldID="Sraddha"
            case "Prapti":oldID="Labha"
            default:oldID=definition.id
            }
            guard Sahams.order.contains(oldID) else { return failed(definition,"Postojeća metoda ne definira ovu sahamu.") }
            do {
                let values=try Sahams.calculate(ascendant:context.chart.ascendantLongitude,positions:context.chart.positions,
                    isDay:context.isDay,convention:.parasharaLight,houseCusps:context.houseCusps)
                let source=SahamaSourceReference(id:"app-pl9-existing20",work:"Postojeća aplikacija / PL9",author:"Jyotish",
                    chapter:"Sahams.parasharaLight",passage:"Postojećih 20 formula")
                let result=SahamaCalculation(definition:definition,formula:nil,longitude:values[oldID],verification:.documentedVariant,
                    appliedCorrection:0,dependencies:[],error:nil,sourceReferences:[source])
                cache[definition.id]=result; return result
            } catch { return failed(definition,error.localizedDescription) }
        }
        func point(_ point: SahamaPoint) throws -> Double {
            let value: Double
            switch point {
            case .ascendant:value=context.chart.ascendantLongitude
            case .constant(let number):value=number
            case .planet(let name):
                guard let p=context.chart.positions[name] else { throw Failure.unavailable("Nedostaje planet: \(name).") };value=p.longitude
            case .house(let number):
                guard (1...12).contains(number),let cusps=context.houseCusps,cusps.count==12 else {
                    throw Failure.unavailable("Nedostaju položaji svih 12 kuća.") }
                value=cusps[number-1]
            case .houseLord(let number):
                guard context.chart.ascendantLongitude.isFinite,(1...12).contains(number) else { throw Failure.unavailable("Nevaljana kuća.") }
                let name=Astro.signLords[(context.chart.ascendantSign+number-1)%12]
                return try self.point(.planet(name))
            case .planetDispositor(let name):
                let longitude=try self.point(.planet(name))
                return try self.point(.planet(Astro.signLords[Int(longitude/30)]))
            case .saham(let id):
                let result=solve(id)
                guard let longitude=result.longitude else { throw Failure.unavailable("\(id): \(result.error ?? "Nedostupan izračun.")") };value=longitude
            }
            guard value.isFinite else { throw Failure.unavailable("Nekonačna koordinata.") }
            return Astro.normalize(value)
        }
        func evaluate(_ expression: SahamaExpression) throws -> (Double,Double) {
            switch expression {
            case .point(let value):return (try point(value),0)
            case .arc(let a,let b,let c,let correction):
                let first=try point(a),second=try point(b),reference=try point(c)
                let inside=Astro.normalize(reference-second)<=Astro.normalize(first-second)
                let addition: Double=correction == .directedArc && !inside ? 30:0
                return (Astro.normalize(first-second+reference+addition),addition)
            case .ifHouseLord(let house,let planet,let yes,let no):
                guard context.chart.ascendantLongitude.isFinite else { throw Failure.unavailable("Nevaljana lagna.") }
                let name=Astro.signLords[(context.chart.ascendantSign+house-1)%12]
                return try evaluate(name == planet ? yes:no)
            case .rebase(let base,let house):return try rebase(baseID:base,relativeHouse:house)
            }
        }
        func rebase(baseID: String,relativeHouse: Int) throws -> (Double,Double) {
            guard (1...12).contains(relativeHouse) else { throw Failure.unavailable("Relativna kuća mora biti između 1 i 12.") }
            let asc=try point(.house(relativeHouse))
            guard let cusps=context.houseCusps,cusps.count==12 else { throw Failure.unavailable("Nedostaju kuće za izvedenu sahamu.") }
            let rebasedCusps=(0..<12).map { cusps[($0+relativeHouse-1)%12] }
            let chart=Chart(julianDay:context.chart.julianDay,ascendantLongitude:asc,positions:context.chart.positions)
            let rebased=SahamaChartContext(chart:chart,isDay:context.isDay,latitude:context.latitude,longitude:context.longitude,
                houseCusps:rebasedCusps,yearLord:context.yearLord,munthaLord:context.munthaLord,heliacalVisibility:context.heliacalVisibility)
            let result=Solver(context:rebased,method:.balabhadra).solve(baseID)
            guard let longitude=result.longitude else { throw Failure.unavailable(result.error ?? "Nedostupan izvedeni izračun.") }
            return (longitude,result.appliedCorrection)
        }
    }
}
