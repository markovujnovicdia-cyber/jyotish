import Foundation

/// The nine time-dependent Shadbala contributions, in virupas. Values retain
/// full precision; only the presentation layer rounds them.
public struct ShadbalaTimeComponents: Codable, Equatable, Sendable {
    public let nataUnnata: Double
    public let paksha: Double
    public let tribhaga: Double
    public let varsha: Double
    public let maasa: Double
    public let vaara: Double
    public let hora: Double
    public let ayana: Double
    public let yuddha: Double
    public var total: Double {
        // PL9 prints Yuddha alongside these rows but does not add it to Kaala.
        nataUnnata + paksha + tribhaga + varsha + maasa + vaara + hora + ayana
    }
}

public enum ShadbalaTimeError: Error, LocalizedError {
    case invalidInput
    case unsupportedLatitude

    public var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "Nevaljani podaci za Kaala Balu."
        case .unsupportedLatitude:
            return "Shadbala nije dostupna iznad 65° zemljopisne širine: PL9 konvencija za visoke širine još nije potvrđena."
        }
    }
}

/// Classical Kaala Bala with explicit numerical conventions:
///
/// - The Shadbala day is the PL9 Lagna/Sun crossing convention, distinct from
///   the physical sunrise used by Gulika. Nata-Unnata retains the documented
///   1 + 1/365.25 midnight convention rather than local apparent noon.
/// - Paksha does not double the Moon; Mercury is malefic when associated in
///   the same Rashi with a malefic, as in the user's confirmed PL9 preference.
/// - Tri-Bhaga uses thirds of this Shadbala day/night, whereas Hora uses elapsed
///   sixty-minute hours from sunrise, not twelve seasonal day/night hours.
/// - Varsha/Maasa use 360/30-day cycles from the PL9 day-count epoch 2380557.5.
/// - Ayana uses the 23.45-degree sine approximation to Kranti; the
///   seven supplied PL9 values independently distinguish this from the actual
///   latitude-dependent equatorial declination and from doubling the Sun.
///
/// The eight Kaala contributions are calculated here. Yuddha is a separate
/// reported value, excluded from Kaala: its initial zero is an unassigned
/// placeholder that `Shadbala.calculate` replaces after all six strengths and
/// the full totals needed for the war comparison have been calculated.
/// Numerical conventions are independently described by the unaffiliated
/// Ganaka PL9 comparison (commit 08589fa0c0b2b75bb4c99303016f1c651f610035),
/// docs/spec/strengths/shadbala.md; these are not vendor literature citations.
public enum ShadbalaTimeStrength {
    private static let planets = PlanetaryStrength.planets
    private static let weekdayLords = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
    private static let horaOrder = ["Sunce", "Venera", "Merkur", "Mjesec", "Saturn", "Jupiter", "Mars"]

    public static func calculate(
        chart: Chart, latitude: Double, longitude: Double,
        timeConvention: EphemerisTimeConvention = .historical2019Forecast,
        sthana: [String: Double] = [:], dig: [String: Double] = [:]
    ) throws -> [String: ShadbalaTimeComponents] {
        try validate(chart: chart, latitude: latitude, longitude: longitude)
        guard abs(latitude) <= 65 else { throw ShadbalaTimeError.unsupportedLatitude }
        // The shared boundary retains the precomputed Sthana/Dig inputs;
        // Yuddha itself is assigned by the aggregator after the full totals.
        guard sthana.values.allSatisfy(\.isFinite), dig.values.allSatisfy(\.isFinite) else {
            throw ShadbalaTimeError.invalidInput
        }

        let jd = chart.julianDay
        let tropical = try Ephemeris.tropicalPositions(julianDay: jd, timeConvention: timeConvention)
        let solar = try solarDay(chart: chart, latitude: latitude, longitude: longitude,
                                 timeConvention: timeConvention)
        let midnight = (solar.sunrise + solar.sunset) / 2 + pl9DayCycle / 2
        let nightNata = abs(Astro.normalize((jd - midnight) * 360) - 180) / 3
        let daytimeNata = 60 - nightNata
        let dayCount = shadbalaDayCount(julianDay: jd, longitude: longitude, isNight: !solar.isDay)
        let weekday = modulo(dayCount - 1, 7)
        let weekdayLord = weekdayLords[weekday]
        let elapsedHours = (jd - solar.sunrise) * 24
        guard elapsedHours >= 0, elapsedHours < 26 else { throw EphemerisError.unavailableHorizon }
        let horaIndex = Int(floor(elapsedHours))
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

    /// The 23.45° approximation makes Ayana = 30(1 ± sin tropical longitude).
    /// It is deliberately distinct from using measured equatorial latitude.
    public static func ayana(planet: String, tropicalLongitude: Double) throws -> Double {
        guard planets.contains(planet) else { throw TajikaError.invalidPlanet(planet) }
        guard tropicalLongitude.isFinite else { throw ShadbalaTimeError.invalidInput }
        let sine = sin(Astro.normalize(tropicalLongitude) * .pi / 180)
        let signed: Double
        switch planet {
        case "Mjesec", "Saturn": signed = -sine
        case "Merkur": signed = abs(sine)
        default: signed = sine
        }
        return 30 * (1 + signed)
    }

    /// Shared by Paksha and Drig so the user's Mercury preference cannot
    /// silently differ between the two strength calculations.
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
        // PL9's "with malefics" option enumerates these five associates.
        // A waning Moon is malefic for Drig, but does not change Mercury here.
        let malefics = ["Sunce", "Mars", "Saturn", "Rahu", "Ketu"]
        return malefics.contains { name in positions[name]?.signIndex == mercurySign }
    }

    static func meanYearAndMonthLords(dayCount: Int) -> (year: String, month: String) {
        let years = Int(floor(Double(dayCount) / 360))
        let months = Int(floor(Double(dayCount) / 30))
        return (weekdayLords[modulo(3 * years, 7)], weekdayLords[modulo(2 * months, 7)])
    }

    static func shadbalaDayCount(julianDay: Double, longitude: Double, isNight: Bool) -> Int {
        let localDays = julianDay + longitude / 360 - 2_380_557.5
        let whole = floor(localDays)
        return Int(whole) - (isNight && localDays - whole < 0.5 ? 1 : 0)
    }

    private static let pl9DayCycle = 1 + 1 / 365.25

    /// PL9 uses a moving Sun approximation, with one degree of ecliptic motion
    /// per day, to find these crossings. It is not Swiss physical sunrise.
    private static func solarDay(chart: Chart, latitude: Double, longitude: Double,
                                  timeConvention: EphemerisTimeConvention) throws -> (sunrise: Double, sunset: Double, nextSunrise: Double, isDay: Bool) {
        let sun = chart.positions["Sunce"]!.longitude
        let ahead = Astro.normalize(sun - chart.ascendantLongitude)
        let isDay = ahead >= 180
        // PL9's documented substitution of +60° north beyond either polar
        // circle is deliberately not used: the caller rejects that unverified
        // region rather than silently computing different coordinates.
        let dayLatitude = latitude
        let guess = chart.julianDay + ahead / 360 - 1
        func crossing(guess: Double, sunset: Bool) throws -> Double {
            var current = guess
            var priorTime = guess
            var priorError = 0.0
            var slope = 360.0
            for iteration in 0..<9 {
                let ascendant = try Ephemeris.ascendant(julianDay: current, latitude: dayLatitude,
                                                         longitude: longitude, timeConvention: timeConvention)
                let point = sunset ? Double(Float(Astro.normalize(ascendant + 180))) : ascendant
                let target = sun + current - chart.julianDay
                let error = Astro.signedDifference(target - point)
                if abs(error) < 0.001 { return current }
                if iteration > 0 {
                    let elapsed = current - priorTime
                    guard elapsed != 0 else { throw EphemerisError.unavailableHorizon }
                    slope = (priorError - error) / elapsed
                }
                if sunset { slope = Double(Float(slope)) }
                if abs(dayLatitude) >= 60 && abs(dayLatitude) <= 65 && iteration < 3 { slope *= 4 }
                guard slope.isFinite, abs(slope) > 1 else { throw EphemerisError.unavailableHorizon }
                priorTime = current
                priorError = error
                current += error / slope
                guard current.isFinite, abs(current - guess) < 2 else { throw EphemerisError.unavailableHorizon }
            }
            throw EphemerisError.unavailableHorizon
        }
        let sunrise = try crossing(guess: guess, sunset: false)
        let sunset = try crossing(guess: guess + 0.5, sunset: true)
        let nextSunrise = sunrise + pl9DayCycle
        guard sunrise <= chart.julianDay, sunrise < sunset, sunset < nextSunrise,
              chart.julianDay < nextSunrise else {
            throw EphemerisError.unavailableHorizon
        }
        return (sunrise, sunset, nextSunrise, isDay)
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
