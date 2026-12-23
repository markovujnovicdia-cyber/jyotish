import Foundation

/// The nine time-dependent Shadbala contributions, in virupas. Values retain
/// full precision; only the presentation layer rounds them.
public struct ShadbalaTimeComponents: Equatable, Sendable {
    public let nataUnnata: Double
    public let paksha: Double
    public let tribhaga: Double
    public let varsha: Double
    public let maasa: Double
    public let vaara: Double
    // Internal contribution to the total only. Do not serialize calculation
    // intermediates into profile exports or expose a planetary hour report.
    let hora: Double
    public let ayana: Double
    public let yuddha: Double
    public var total: Double {
        nataUnnata + paksha + tribhaga + varsha + maasa + vaara + hora + ayana + yuddha
    }
}

public enum ShadbalaTimeError: Error, LocalizedError {
    case invalidInput
    public var errorDescription: String? { "Nevaljani podaci za Kāla balu." }
}

/// BPHS 27.8–17. The apparent time angle and the solar horizon are distinct.
public enum ShadbalaTimeStrength {
    private static let planets = PlanetaryStrength.planets
    private static let weekdayLords = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
    private static let horaOrder = ["Sunce", "Venera", "Merkur", "Mjesec", "Saturn", "Jupiter", "Mars"]

    public static func calculate(
        chart: Chart, latitude: Double, longitude: Double,
        timeConvention: EphemerisTimeConvention = .currentSwiss,
        sthana: [String: Double] = [:], dig: [String: Double] = [:]
    ) throws -> [String: ShadbalaTimeComponents] {
        try validate(chart: chart, latitude: latitude, longitude: longitude)
        // The shared boundary retains the precomputed Sthana/Dig inputs;
        // Yuddha itself is assigned by the aggregator after the full totals.
        guard sthana.values.allSatisfy(\.isFinite), dig.values.allSatisfy(\.isFinite) else {
            throw ShadbalaTimeError.invalidInput
        }

        let jd = chart.julianDay
        let tropical = try Ephemeris.tropicalPositions(julianDay: jd, timeConvention: timeConvention)
        let solar = try solarDay(chart: chart, latitude: latitude, longitude: longitude,
                                 timeConvention: timeConvention)
        let apparent = jd + longitude / 360 + (try Ephemeris.equationOfTime(jd))
        let daytimeNata = 60 - abs(Astro.signedDifference((apparent - floor(apparent)) * 360)) / 3
        let dayCount = shadbalaDayCount(sunrise: solar.sunrise, longitude: longitude)
        let weekday = modulo(dayCount - 1, 7)
        let weekdayLord = weekdayLords[weekday]
        let horaIndex = min(23, Int(24 * (jd - solar.sunrise) / (solar.nextSunrise - solar.sunrise)))
        let weekdayHoraIndex = horaOrder.firstIndex(of: weekdayLord)!
        let horaLord = horaOrder[(weekdayHoraIndex + horaIndex) % 7]

        let isDay = solar.isDay
        let partStart = isDay ? solar.sunrise : solar.sunset
        let partEnd = isDay ? solar.sunset : solar.nextSunrise
        let third = min(2, Int((jd - partStart) / (partEnd - partStart) * 3))
        let thirdLord = (isDay ? ["Merkur", "Sunce", "Saturn"] : ["Mjesec", "Venera", "Mars"])[third]

        let meanLords = meanYearAndMonthLords(dayCount: dayCount)
        let elongation = abs(Astro.signedDifference(chart.positions["Mjesec"]!.longitude - chart.positions["Sunce"]!.longitude))
        let beneficPaksha = elongation / 3
        let mercuryMalefic = try isMercuryMalefic(positions: chart.positions)

        var results: [String: ShadbalaTimeComponents] = [:]
        for name in planets {
            guard let position = tropical[name], position.longitude.isFinite else {
                throw TajikaError.missingPlanet(name)
            }
            let nata: Double
            if name == "Merkur" { nata = 60 }
            else if ["Sunce", "Jupiter", "Venera"].contains(name) { nata = daytimeNata }
            else { nata = 60 - daytimeNata }
            let isBenefic = ["Mjesec", "Jupiter", "Venera"].contains(name) || (name == "Merkur" && !mercuryMalefic)
            results[name] = ShadbalaTimeComponents(
                nataUnnata: nata,
                paksha: isBenefic ? beneficPaksha : 60 - beneficPaksha,
                tribhaga: name == "Jupiter" || name == thirdLord ? 60 : 0,
                varsha: name == meanLords.year ? 15 : 0,
                maasa: name == meanLords.month ? 30 : 0,
                vaara: name == weekdayLord ? 45 : 0,
                hora: name == horaLord ? 60 : 0,
                ayana: try ayana(planet: name, tropicalLongitude: position.longitude),
                yuddha: 0
            )
        }
        return results
    }

    /// BPHS 27.15–17. Piecewise 45, 33 and 12, before division by three.
    /// The Sun's second contribution enters separately as Chesta (27.18).
    public static func ayana(planet: String, tropicalLongitude: Double) throws -> Double {
        guard planets.contains(planet) else { throw TajikaError.invalidPlanet(planet) }
        guard tropicalLongitude.isFinite else { throw ShadbalaTimeError.invalidInput }
        let angle = Astro.normalize(tropicalLongitude)
        let arc = abs(90 - abs(angle.truncatingRemainder(dividingBy: 180) - 90))
        let first: Double = min(30, arc)
        let second: Double = min(30, max(0, arc - 30))
        let third: Double = max(0, arc - 60)
        let magnitude: Double = (45 * first + 33 * second + 12 * third) / 90
        let north = angle < 180
        let add = planet == "Merkur" || (north != ["Mjesec","Saturn"].contains(planet))
        return 30 + (add ? magnitude : -magnitude)
    }

    public static func isMercuryMalefic(positions: [String: PlanetPosition]) throws -> Bool {
        for name in planets {
            guard let position = positions[name] else { throw TajikaError.missingPlanet(name) }
            guard position.name == name, position.longitude.isFinite else { throw ShadbalaTimeError.invalidInput }
        }
        for name in ["Rahu", "Ketu"] {
            if let position = positions[name] {
                guard position.name == name, position.longitude.isFinite else { throw ShadbalaTimeError.invalidInput }
            }
        }
        let mercurySign = positions["Merkur"]!.signIndex
        var malefics = ["Sunce", "Mars", "Saturn", "Rahu", "Ketu"]
        if Astro.normalize(positions["Mjesec"]!.longitude - positions["Sunce"]!.longitude) >= 180 {
            malefics.append("Mjesec")
        }
        return malefics.contains { name in positions[name]?.signIndex == mercurySign }
    }

    static func meanYearAndMonthLords(dayCount: Int) -> (year: String, month: String) {
        let years = Int(floor(Double(dayCount) / 360))
        let months = Int(floor(Double(dayCount) / 30))
        return (weekdayLords[modulo(3 * years, 7)], weekdayLords[modulo(2 * months, 7)])
    }

    // Ahargana anchor in the note to BPHS 27.13, Sunday 1860-01-01.
    static func shadbalaDayCount(sunrise: Double, longitude: Double) -> Int {
        714_404_108_573 + Int(floor(sunrise + longitude / 360 - 2_400_410.5))
    }

    private static func solarDay(chart: Chart, latitude: Double, longitude: Double,
                                 timeConvention: EphemerisTimeConvention) throws
        -> (sunrise: Double, sunset: Double, nextSunrise: Double, isDay: Bool) {
        let jd = chart.julianDay
        func crossing(_ start: Double, rise: Bool) throws -> Double {
            try Ephemeris.riseOrSet(julianDay: start, latitude: latitude, longitude: longitude,
                                    isRise: rise, timeConvention: timeConvention)
        }
        let midnight = floor(jd + longitude / 360 - 0.5) + 0.5 - longitude / 360
        let today = try crossing(midnight, rise: true)
        let start = jd < today ? try crossing(midnight - 1, rise: true) : today
        let end = jd < today ? today : try crossing(midnight + 1, rise: true)
        let sunset = try crossing(start, rise: false)
        guard start <= jd, jd < end, start < sunset, sunset < end, end - start < 1.1 else {
            throw EphemerisError.unavailableHorizon
        }
        return (start, sunset, end, jd < sunset)
    }

    private static func validate(chart: Chart, latitude: Double, longitude: Double) throws {
        guard chart.julianDay.isFinite, (2_378_496.5..<2_597_641.5).contains(chart.julianDay),
              latitude.isFinite, longitude.isFinite, abs(latitude) < 90, abs(longitude) <= 180 else {
            throw ShadbalaTimeError.invalidInput
        }
        for name in planets {
            guard let position = chart.positions[name] else { throw TajikaError.missingPlanet(name) }
            guard position.name == name, position.longitude.isFinite, position.speed.isFinite,
                  (0..<360).contains(position.longitude) else { throw ShadbalaTimeError.invalidInput }
        }
    }

    private static func modulo(_ value: Int, _ modulus: Int) -> Int {
        let remainder = value % modulus
        return remainder < 0 ? remainder + modulus : remainder
    }
}
