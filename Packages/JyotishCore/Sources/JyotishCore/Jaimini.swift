import Foundation

/// A snapshot of one sidereal D1. No solar-year dependency or date-specific ranking.
public struct Jaimini: Sendable {
    public enum Role: String, CaseIterable, Sendable {
        case AK, AmK, BK, MK, PK, GK, DK

        public var name: String {
            switch self {
            case .AK: return "Atmakaraka"
            case .AmK: return "Amatyakaraka"
            case .BK: return "Bhratrukaraka"
            case .MK: return "Matrukaraka"
            case .PK: return "Putrakaraka"
            case .GK: return "Gnatikaraka"
            case .DK: return "Darakaraka"
            }
        }

        public var meaning: String {
            switch self {
            case .AK: return "osoba i sebstvo"
            case .AmK: return "savjetnik, djelovanje i zanimanje"
            case .BK: return "braća i sestre"
            case .MK: return "majka"
            case .PK: return "djeca"
            case .GK: return "srodnici i suparnici"
            case .DK: return "bračni partner"
            }
        }
    }

    public struct Planet: Identifiable, Equatable, Sendable {
        public let position: PlanetPosition
        public var id: String { position.name }
        public var sign: Int { position.signIndex }
        public var degree: Double { position.degree }
        public var quarter: Int { Int(degree / 7.5) + 1 }
        public var dispositor: String { Astro.signLords[sign] }
        public let navamsha: Int
        public let house: Int?
    }

    public struct Karaka: Identifiable, Equatable, Sendable {
        public let planet: Planet
        public let rank: Int
        public let roles: [Role]
        public var id: String { planet.id }
        public var role: Role? { roles.count == 1 ? roles.first : nil }
    }

    public let ascendant: Int?
    public let planets: [Planet]
    public let missing: [String]
    public let karakas: [Karaka]
    private let lunarFraction: Double?

    public init(chart: Chart) {
        self.init(chart: chart, lunarFraction: try? Dasha.lunarTimeFraction(chart: chart))
    }

    // Explicit fraction also permits testing a synthetic D1 without ephemeris lookups.
    init(chart: Chart, lunarFraction: Double?) {
        self.lunarFraction = lunarFraction
        let lagna = try? Varga.d1.ascendantSign(chart: chart)
        ascendant = lagna
        let valid = Astro.planetOrder.compactMap { name -> Planet? in
            guard let input = chart.positions[name], input.name == name,
                  let d9 = try? Varga.d9.signIndex(longitude: input.longitude) else { return nil }
            let point = PlanetPosition(name: name, longitude: input.longitude, speed: input.speed)
            return Planet(position: point, navamsha: d9,
                          house: lagna.map { Astro.house(sign: point.signIndex, ascendantSign: $0) })
        }
        planets = valid
        let names = Set(valid.map(\.id))
        missing = Astro.planetOrder.filter { !names.contains($0) }
        let classical = valid.filter { PlanetaryStrength.planets.contains($0.id) }
        let roles = Role.allCases
        guard classical.count == roles.count else {
            karakas = []
            return
        }
        // Every member of a tie shares its rank and the same unresolved role range.
        karakas = classical.sorted { $0.degree > $1.degree }.map { planet in
            let higher = classical.filter { $0.degree > planet.degree }.count
            let equal = classical.filter { $0.degree == planet.degree }.count
            return Karaka(planet: planet, rank: higher + 1, roles: Array(roles[higher..<(higher + equal)]))
        }
    }

    public static func aspectSigns(from sign: Int) -> [Int] {
        (0..<12).filter { other in
            switch sign % 3 {
            case 0: return other % 3 == 1 && other != (sign + 1) % 12
            case 1: return other % 3 == 0 && other != (sign + 11) % 12
            default: return other % 3 == 2 && other != sign
            }
        }
    }

    public func occupants(of sign: Int) -> [Planet] { planets.filter { $0.sign == sign } }

    public enum Level: String, CaseIterable, Sendable {
        case maha = "Mahadaša", antar = "Antardaša", pratyantar = "Pratjantardaša"
    }

    public struct Periods: Equatable, Sendable {
        private let lords: [String]
        init(lords: [String]) { self.lords = Array(lords.prefix(3)) }
        public func levels(for planet: String) -> [Level] {
            zip(Level.allCases, lords).compactMap { $1 == planet ? $0 : nil }
        }
    }

    public func periods(birthDate: Date, at date: Date) -> Periods? {
        guard let lunarFraction, date >= birthDate,
              let moon = planets.first(where: { $0.id == "Mjesec" }),
              let active = try? Dasha.currentFiveLevels(moonLongitude: moon.position.longitude,
                  birthDate: birthDate, elapsedFraction: lunarFraction, at: date, yearConvention: .julian)
        else { return nil }
        return Periods(lords: active.map(\.lord))
    }
}
