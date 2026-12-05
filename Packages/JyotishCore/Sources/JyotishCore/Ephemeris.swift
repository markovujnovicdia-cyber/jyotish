import Foundation
import CSwissEphemeris

public enum Astro {
    public static let signs = ["Ovan", "Bik", "Blizanci", "Rak", "Lav", "Djevica", "Vaga", "Škorpion", "Strijelac", "Jarac", "Vodenjak", "Ribe"]
    public static let planetOrder = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn", "Rahu", "Ketu"]
    public static let signLords = ["Mars", "Venera", "Merkur", "Mjesec", "Sunce", "Merkur", "Venera", "Mars", "Jupiter", "Saturn", "Saturn", "Jupiter"]
    public static func normalize(_ value: Double) -> Double {
        let result = value.truncatingRemainder(dividingBy: 360)
        let wrapped = result < 0 ? result + 360 : result
        // Negative subnormal inputs can round up to exactly 360 on addition.
        // Keep the canonical half-open interval safe for sign array indexing.
        return wrapped >= 360 ? 0 : wrapped
    }
    public static func signedDifference(_ value: Double) -> Double { normalize(value + 180) - 180 }
    public static func house(sign: Int, ascendantSign: Int) -> Int { ((sign - ascendantSign) % 12 + 12) % 12 + 1 }
}

public struct PlanetPosition: Codable, Equatable, Sendable {
    public let name: String
    public let longitude: Double
    public let speed: Double
    public var isRetrograde: Bool { speed < 0 }
    public var signIndex: Int { Int(longitude / 30) }
    public var sign: String { Astro.signs[signIndex] }
    public var degree: Double { longitude.truncatingRemainder(dividingBy: 30) }
    public init(name: String, longitude: Double, speed: Double) {
        self.name = name
        self.longitude = Astro.normalize(longitude)
        self.speed = speed
    }
}

public struct Chart: Codable, Sendable {
    public let julianDay: Double
    public let ascendantLongitude: Double
    public let positions: [String: PlanetPosition]
    public var ascendantSign: Int { Int(ascendantLongitude / 30) }
    public init(julianDay: Double, ascendantLongitude: Double, positions: [String: PlanetPosition]) {
        self.julianDay = julianDay
        self.ascendantLongitude = Astro.normalize(ascendantLongitude)
        self.positions = positions
    }
}

/// Apparent geocentric tropical coordinates. These are separate from the
/// sidereal longitudes used to draw charts; latitude is ecliptic latitude.
public struct TropicalPosition: Codable, Equatable, Sendable {
    public let longitude: Double
    public let latitude: Double
    public let distanceAU: Double
    public let speed: Double
}

public enum EphemerisError: Error, LocalizedError {
    case invalidCoordinates, unsupportedDate, missingResources, calculation(String), unavailableHorizon
    case resourcePathTooLong, resourcePreparation(String), conflictingResourceOverride
    public var errorDescription: String? {
        switch self {
        case .invalidCoordinates: return "Koordinate moraju biti konačne: širina između −90° i 90°, dužina od −180° do 180°."
        case .unsupportedDate: return "Ugrađene efemeride podržavaju datume od 1800. do 2399. godine."
        case .missingResources: return "Ugrađene Swiss Ephemeris datoteke nisu pronađene."
        case .resourcePathTooLong: return "Putanja efemerida je preduga za Swiss Ephemeris, a kratka lokalna mapa nije dostupna."
        case .resourcePreparation(let reason): return "Lokalne efemeride nije moguće pripremiti: \(reason)"
        case .conflictingResourceOverride: return "Varijabla SE_EPHE_PATH nadjačava ugrađene efemeride. Uklonite je iz postavki pokretanja aplikacije."
        case .calculation(let reason): return "Izračun efemerida nije uspio: \(reason)"
        case .unavailableHorizon: return "Izlazak ili zalazak Sunca nije dostupan za ovu lokaciju i datum."
        }
    }
}

/// Explicit coordinate conventions for the mean lunar node. These never alter
/// the seven classical planets, ayanamsha configuration or ascendant.
public enum LunarNodeConvention: String, Codable, Sendable {
    case swissSidereal
    /// Mean tropical node without nutation, less true Lahiri ayanamsha.
    case meanTropicalTrueAyanamsa
}

/// Astronomical time conversion is distinct from civil display time zones.
public enum EphemerisTimeConvention: String, Codable, Sendable {
    case currentSwiss
    /// Official historical Swiss future forecast after its 2019 table end;
    /// earlier observational epochs retain the current Swiss Delta T model.
    case historical2019Forecast
    /// PL9's complete Swiss 2.00.00 Delta T model and UT-based house geometry.
    /// The two earlier modes retain their previous numerical behavior.
    case parasharaLight2000
}

/// Swiss Ephemeris owns process-global state. Every C entry is serialized and its
/// resource path/Lahiri mode restored under the same lock. No network is used.
public enum Ephemeris {
    private static let lock = NSRecursiveLock()
    private static let resources = EphemerisResources()
    private static let codes: [(String, Int32)] = [
        ("Sunce", 0), ("Mjesec", 1), ("Mars", 4), ("Merkur", 2),
        ("Jupiter", 5), ("Venera", 3), ("Saturn", 6), ("Rahu", 10)
    ]
    public static var version: String {
        lock.lock(); defer { lock.unlock() }
        return String(cString: jy_version())
    }
    public static let backendDescription = "Swiss Ephemeris · ugrađene efemeride · Lahiri · mean Rahu · Whole Sign"
    public static var licenseNotice: String {
        guard let directory = Bundle.module.url(forResource: "Licenses", withExtension: nil),
              let notice = try? String(contentsOf: directory.appendingPathComponent("Swiss-Ephemeris-NOTICE.txt"), encoding: .utf8),
              let agpl = try? String(contentsOf: directory.appendingPathComponent("AGPL-3.0.txt"), encoding: .utf8) else {
            return "Swiss Ephemeris: GNU AGPL v3 ili Professional License. Licencni tekstovi nisu pronađeni u paketu aplikacije."
        }
        return notice + "\n\n" + agpl
    }
    public static func julianDay(date: Date) -> Double { date.timeIntervalSince1970 / 86400 + 2440587.5 }
    public static func date(julianDay: Double) -> Date { Date(timeIntervalSince1970: (julianDay - 2440587.5) * 86400) }
    /// Gregorian 1800-01-01 through 2400-01-01 (exclusive).
    public static let supportedJulianDays = 2378496.5..<2597641.5

    private static func configure(julianDay: Double,
                                   timeConvention: EphemerisTimeConvention = .currentSwiss) throws {
        // Gregorian 1800-01-01 through 2400-01-01 (exclusive).
        guard julianDay.isFinite, supportedJulianDays.contains(julianDay) else { throw EphemerisError.unsupportedDate }
        guard let source = Bundle.module.url(forResource: "Ephemeris", withExtension: nil) else {
            throw EphemerisError.missingResources
        }
        let directory = try resources.directory(bundleDirectory: source)
        let status = directory.path.withCString { jy_set_path($0) }
        if status == -2 { throw EphemerisError.conflictingResourceOverride }
        guard status == 0 else { throw EphemerisError.resourcePathTooLong }
        let timeMode: Int32
        switch timeConvention {
        case .currentSwiss: timeMode = 0
        case .historical2019Forecast: timeMode = 1
        case .parasharaLight2000: timeMode = 2
        }
        guard jy_set_time_convention(julianDay, timeMode) == 0 else {
            throw EphemerisError.calculation("Nevaljana konvencija astronomskog vremena.")
        }
    }
    private static func coordinates(_ latitude: Double, _ longitude: Double) throws {
        guard latitude.isFinite, longitude.isFinite, latitude > -90, latitude < 90,
              longitude >= -180, longitude <= 180 else { throw EphemerisError.invalidCoordinates }
    }
    private static func values(julianDay: Double, body: Int32,
                               nodeConvention: LunarNodeConvention = .swissSidereal) throws -> [Double] {
        var output = [Double](repeating: 0, count: 6)
        var error = [CChar](repeating: 0, count: 256)
        let status = body == 10 && nodeConvention == .meanTropicalTrueAyanamsa
            ? jy_mean_node_true_ayanamsa(julianDay, &output, &error)
            : jy_calc(julianDay, body, &output, &error)
        guard status >= 0 else { throw EphemerisError.calculation(String(cString: error)) }
        // Never silently replace bundled Swiss data with Moshier/JPL results.
        guard status & 2 != 0 else { throw EphemerisError.calculation("Swiss datoteke nisu korištene: \(String(cString: error))") }
        guard output.allSatisfy(\.isFinite) else { throw EphemerisError.calculation("Nekonačan položaj") }
        return output
    }
    public static func positions(julianDay: Double,
                                  nodeConvention: LunarNodeConvention = .swissSidereal,
                                  timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> [String: PlanetPosition] {
        lock.lock(); defer { lock.unlock() }
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        var result: [String: PlanetPosition] = [:]
        for (name, code) in codes {
            let output = try values(julianDay: julianDay, body: code, nodeConvention: nodeConvention)
            result[name] = PlanetPosition(name: name, longitude: output[0], speed: output[3])
        }
        if let rahu = result["Rahu"] {
            result["Ketu"] = PlanetPosition(name: "Ketu", longitude: rahu.longitude + 180, speed: rahu.speed)
        }
        return result
    }
    public static func tropicalPositions(julianDay: Double,
                                         timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> [String: TropicalPosition] {
        lock.lock(); defer { lock.unlock() }
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        var result: [String: TropicalPosition] = [:]
        for (name, code) in codes where code != 10 {
            var output = [Double](repeating: 0, count: 6)
            var error = [CChar](repeating: 0, count: 256)
            let status = jy_calc_tropical(julianDay, code, &output, &error)
            guard status >= 0, status & 2 != 0, output.allSatisfy(\.isFinite), output[2] > 0 else {
                throw EphemerisError.calculation("Tropski položaj \(name): \(String(cString: error))")
            }
            result[name] = TropicalPosition(longitude: Astro.normalize(output[0]), latitude: output[1],
                                            distanceAU: output[2], speed: output[3])
        }
        return result
    }

    public static func ascendant(julianDay: Double, latitude: Double, longitude: Double,
                                  timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Double {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        if timeConvention == .parasharaLight2000 {
            return try configuredParasharaLightAngles(julianDay: julianDay, latitude: latitude, longitude: longitude).ascendant
        }
        var ascendant = 0.0
        guard jy_ascendant(julianDay, latitude, longitude, &ascendant) >= 0, ascendant.isFinite else {
            throw EphemerisError.calculation("Ascendent nije dostupan")
        }
        return Astro.normalize(ascendant)
    }
    public static func chart(date: Date, latitude: Double, longitude: Double,
                              nodeConvention: LunarNodeConvention = .swissSidereal,
                              timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Chart {
        let jd = julianDay(date: date)
        return try Chart(julianDay: jd, ascendantLongitude: ascendant(julianDay: jd, latitude: latitude, longitude: longitude, timeConvention: timeConvention), positions: positions(julianDay: jd, nodeConvention: nodeConvention, timeConvention: timeConvention))
    }
    /// Explicit generic chart for callers that need Swiss geometry at polar
    /// latitudes while retaining the selected planetary/time profile. This is
    /// never an implicit fallback for PL9 Lagna, Sripati or Saham geometry.
    public static func chartWithSwissGeometry(date: Date, latitude: Double, longitude: Double,
                                               nodeConvention: LunarNodeConvention = .swissSidereal,
                                               timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Chart {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        let jd = julianDay(date: date)
        try configure(julianDay: jd, timeConvention: timeConvention)
        var ascendant = 0.0
        guard jy_ascendant(jd, latitude, longitude, &ascendant) >= 0, ascendant.isFinite else {
            throw EphemerisError.calculation("Swiss ascendent nije dostupan.")
        }
        return try Chart(julianDay: jd, ascendantLongitude: Astro.normalize(ascendant),
                          positions: positions(julianDay: jd, nodeConvention: nodeConvention, timeConvention: timeConvention))
    }
    public static func sunLongitude(julianDay: Double,
                                     timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Double {
        lock.lock(); defer { lock.unlock() }
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        return Astro.normalize(try values(julianDay: julianDay, body: 0)[0])
    }
    public static func isDaytime(julianDay: Double, latitude: Double, longitude: Double,
                                  timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Bool {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        var altitude = 0.0
        var error = [CChar](repeating: 0, count: 256)
        let status = jy_daytime(julianDay, latitude, longitude, &altitude, &error)
        guard status >= 0, status & 2 != 0, altitude.isFinite else {
            throw EphemerisError.calculation(String(cString: error))
        }
        return altitude >= 0
    }
    public static func riseOrSet(julianDay: Double, latitude: Double, longitude: Double, isRise: Bool,
                                  timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Double {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        var result = 0.0
        var error = [CChar](repeating: 0, count: 256)
        guard jy_rise_set(julianDay, latitude, longitude, isRise ? 1 : 0, &result, &error) >= 0, result.isFinite else {
            throw EphemerisError.unavailableHorizon
        }
        return result
    }
    public static func sunriseSunset(julianDay: Double, latitude: Double, longitude: Double,
                                       timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> (sunrise: Double, sunset: Double) {
        try (riseOrSet(julianDay: julianDay - 0.5, latitude: latitude, longitude: longitude, isRise: true, timeConvention: timeConvention),
             riseOrSet(julianDay: julianDay - 0.5, latitude: latitude, longitude: longitude, isRise: false, timeConvention: timeConvention))
    }

    /// Twelve Sripati house midpoints, with house 1 at index zero.
    /// These angles do not replace whole-sign house lord selection.
    public static func sripatiCusps(julianDay: Double, latitude: Double, longitude: Double,
                                    timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> [Double] {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        if timeConvention == .parasharaLight2000 {
            return try configuredParasharaLightAngles(julianDay: julianDay, latitude: latitude, longitude: longitude).sripatiMidpoints
        }
        var cusps = [Double](repeating: 0, count: 12)
        guard jy_sripati_cusps(julianDay, latitude, longitude, &cusps) >= 0,
              cusps.allSatisfy(\.isFinite) else {
            throw EphemerisError.calculation("Sripati kuće nisu dostupne.")
        }
        return cusps.map(Astro.normalize)
    }

    /// Explicit Swiss house geometry, matching chartWithSwissGeometry while
    /// retaining the caller's planetary/time convention at polar latitudes.
    public static func sripatiCuspsWithSwissGeometry(julianDay: Double, latitude: Double, longitude: Double,
                                                     timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> [Double] {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        var cusps = [Double](repeating: 0, count: 12)
        guard jy_sripati_cusps(julianDay, latitude, longitude, &cusps) >= 0,
              cusps.allSatisfy(\.isFinite) else { throw EphemerisError.calculation("Sripati kuće nisu dostupne.") }
        return cusps.map(Astro.normalize)
    }

    /// Mean Lahiri ayanamsha without nutation. The PL9 house helper applies
    /// its independently documented 0.1382″ library difference itself.
    public static func meanLahiriAyanamsha(julianDay: Double,
                                         timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Double {
        lock.lock(); defer { lock.unlock() }
        try configure(julianDay: julianDay, timeConvention: timeConvention)
        return try configuredMeanLahiriAyanamsha(julianDay: julianDay)
    }

    public static func parasharaLightHouseAngles(julianDay: Double, latitude: Double,
                                                  longitude: Double) throws -> ParasharaLightHouseAngles {
        lock.lock(); defer { lock.unlock() }
        try coordinates(latitude, longitude)
        try configure(julianDay: julianDay, timeConvention: .parasharaLight2000)
        return try configuredParasharaLightAngles(julianDay: julianDay, latitude: latitude, longitude: longitude)
    }

    public static func parasharaLightDeltaTSeconds(julianDay: Double) throws -> Double {
        let seconds = jy_parashara_light_2000_delta_t_seconds(julianDay)
        guard seconds.isFinite else { throw EphemerisError.unsupportedDate }
        return seconds
    }

    private static func configuredMeanLahiriAyanamsha(julianDay: Double) throws -> Double {
        var angle = 0.0
        var error = [CChar](repeating: 0, count: 256)
        let status = jy_mean_lahiri_ayanamsha(julianDay, &angle, &error)
        guard status >= 0, status & 2 != 0, angle.isFinite else {
            throw EphemerisError.calculation("Srednja Lahiri ayanamsha nije dostupna: \(String(cString: error))")
        }
        return Astro.normalize(angle)
    }

    private static func configuredParasharaLightAngles(julianDay: Double, latitude: Double,
                                                        longitude: Double) throws -> ParasharaLightHouseAngles {
        try ParasharaLightAngles.calculate(julianDay: julianDay, latitude: latitude, longitude: longitude,
                                           meanLahiriAyanamsha: configuredMeanLahiriAyanamsha(julianDay: julianDay))
    }
}
