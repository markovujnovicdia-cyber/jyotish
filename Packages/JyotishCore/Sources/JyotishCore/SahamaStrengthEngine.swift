import Foundation

public enum SahamaStrengthClass: String, Codable, Sendable {
    case strong, weak, undetermined
    public var label: String {
        switch self { case .strong: return "Snažna"; case .weak: return "Slaba"; case .undetermined: return "—" }
    }
}

/// Numerical strengths remain separate observations. They are not converted
/// into undocumented thresholds for the strength judgement in Hāyanaratna 4.6.
public struct SahamaStrengthAssessment: Codable, Equatable, Sendable {
    public let longitude: Double
    public let sign: Int
    public let house: Int
    public let lord: String
    public let lordSign: Int
    public let lordHouse: Int
    public let dignities: [String]
    public let aspectsAscendant: Bool
    public let conclusion: SahamaStrengthClass
    public let panchavargiya: Double?
    public let harsha: Int?
    public let isRetrograde: Bool
    public let solarSeparation: Double
    /// Unknown visibility is not treated as either rising or combustion.
    public let heliacallyRisen: Bool?
    public let isCombust: Bool?
    public let sources: [SahamaSourceReference]
}

public enum SahamaStrengthEngine {
    public static let authority = SahamaSourceReference(
        id: "H4.6.Samarasimha.Strength", author: "Samarasiṃha, citira Balabhadra",
        chapter: "4.6", passage: "Tājikaśāstra: dostojanstva i aspekt lagne", pages: "395")

    public static func evaluate(longitude: Double, context: SahamaChartContext) throws -> SahamaStrengthAssessment {
        guard longitude.isFinite, (0..<360).contains(longitude),
              context.chart.ascendantLongitude.isFinite,
              (0..<360).contains(context.chart.ascendantLongitude) else { throw TajikaError.invalidCoordinate }
        let sign = Int(longitude / 30), lord = Astro.signLords[sign]
        guard let point = context.chart.positions[lord] else { throw TajikaError.missingPlanet(lord) }
        guard let sun = context.chart.positions["Sunce"] else { throw TajikaError.missingPlanet("Sunce") }
        guard point.longitude.isFinite, point.speed.isFinite,
              (0..<360).contains(point.longitude) else { throw TajikaError.invalidCoordinate }
        var dignities: [String] = []
        if Astro.signLords[point.signIndex] == lord { dignities.append("Vlastiti znak") }
        if PlanetDignity.exaltation[lord]?.0 == point.signIndex { dignities.append("Egzaltacija") }
        if PlanetaryStrength.huddaLord(sign: point.signIndex, degree: point.degree) == lord {
            dignities.append("Vlastita hudda")
        }
        let navamsha = try Varga.d9.signIndex(longitude: point.longitude)
        if Astro.signLords[navamsha] == lord { dignities.append("Vlastita navamsha") }
        let aspectsAscendant = Tajika.aspect(signA: point.signIndex, signB: context.chart.ascendantSign) != nil
        // The text explicitly makes absence of the ascendant aspect decisive.
        // Absence of the four checked dignities is NOT proof of weakness:
        // triplicity/decan terminology differs between the cited authors.
        let conclusion: SahamaStrengthClass = !aspectsAscendant ? .weak
            : (!dignities.isEmpty ? .strong : .undetermined)
        let rows = try PlanetaryStrength.calculate(chart: context.chart, isDaytime: context.isDay)
        let row = rows.first { $0.planet == lord }
        return SahamaStrengthAssessment(
            longitude: longitude, sign: sign,
            house: Astro.house(sign: sign, ascendantSign: context.chart.ascendantSign),
            lord: lord, lordSign: point.signIndex,
            lordHouse: Astro.house(sign: point.signIndex, ascendantSign: context.chart.ascendantSign),
            dignities: dignities, aspectsAscendant: aspectsAscendant, conclusion: conclusion,
            panchavargiya: row?.panchavargiya.total, harsha: row?.harsha.total,
            isRetrograde: point.isRetrograde,
            solarSeparation: abs(Astro.signedDifference(point.longitude - sun.longitude)),
            heliacallyRisen: context.heliacalVisibility[lord], isCombust: nil,
            sources: [authority,
                SahamaSourceReference(id: "H2.5.Dignity", chapter: "2.5", pages: "185–197",
                    note: "Panchavargiya i Harsha su zasebni postojeći brojčani pokazatelji; pragovi se ne prenose u pravilo 4.6.")])
    }
}
