import Foundation

/// Source provenance belongs to the calculation, independently of presentation.
public struct SahamaSourceReference: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let work: String
    public let author: String
    public let chapter: String
    public let passage: String
    public let pages: String
    public let note: String?
    public init(id: String, work: String = "Hāyanaratna", author: String = "Balabhadra",
                chapter: String, passage: String = "", pages: String = "", note: String? = nil) {
        self.id = id; self.work = work; self.author = author; self.chapter = chapter
        self.passage = passage; self.pages = pages; self.note = note
    }
    public var citation: String {
        [author, work, chapter, passage, pages.isEmpty ? "" : "str. \(pages)"]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

public enum SahamaMethod: String, Codable, CaseIterable, Sendable, Identifiable {
    case balabhadra, nilakantha, documented, compatibility
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .balabhadra: return "Hayanaratna / Balabhadra"
        case .nilakantha: return "Nilakantha"
        case .documented: return "Ostale dokumentirane metode"
        case .compatibility: return "Postojeća metoda / PL9"
        }
    }
}

public enum SahamaVerification: String, Codable, Sendable {
    case verified, documentedVariant, unverified
    public var permitsStrictAssessment: Bool { self == .verified }
}

/// The same ephemeris chart is used throughout. No ayanamsha or node settings
/// are changed by selecting a Sahama formula convention.
public struct SahamaChartContext: Sendable {
    public let chart: Chart
    public let isDay: Bool
    public let latitude: Double
    public let longitude: Double
    public let houseCusps: [Double]?
    public let yearLord: String?
    public let munthaLord: String?
    /// Visibility cannot be inferred merely from lack of combustion.
    public let heliacalVisibility: [String: Bool]
    public var ascendantLord: String { Astro.signLords[chart.ascendantSign] }
    public var date: Date { Ephemeris.date(julianDay: chart.julianDay) }
    public init(chart: Chart, isDay: Bool, latitude: Double = 0, longitude: Double = 0,
                houseCusps: [Double]? = nil, yearLord: String? = nil,
                munthaLord: String? = nil, heliacalVisibility: [String: Bool] = [:]) {
        self.chart = chart; self.isDay = isDay; self.latitude = latitude; self.longitude = longitude
        self.houseCusps = houseCusps; self.yearLord = yearLord; self.munthaLord = munthaLord
        self.heliacalVisibility = heliacalVisibility
    }
}
