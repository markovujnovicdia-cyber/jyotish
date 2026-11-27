import Foundation

public enum ShadbalaError: Error, LocalizedError {
    case missingPlanet(String)
    case invalidInput(String)
    case missingComponent(planet: String, component: String)
    case unsupported(String)

    public var errorDescription: String? {
        switch self {
        case .missingPlanet(let planet): return "Shadbala: nedostaje položaj planeta \(planet)."
        case .invalidInput(let message): return message
        case .missingComponent(let planet, let component): return "Shadbala: \(component) za planet \(planet) nije izračunata."
        case .unsupported(let message): return message
        }
    }
}

public struct ShadbalaSthana: Codable, Equatable, Sendable {
    public let uchcha: Double
    public let saptaVargaja: Double
    public let ojhayugma: Double
    public let kendradi: Double
    public let drekkana: Double
    public var total: Double { uchcha + saptaVargaja + ojhayugma + kendradi + drekkana }
}

/// Strengths are in virupas. Totals and ratios retain their precision. Rank
/// follows the PL9 printed-page convention, including its rounded-ratio ties.
/// This is distinct from Tajika Panchavargiya and Harsha strength.
public struct ShadbalaRow: Codable, Equatable, Sendable, Identifiable {
    public let planet: String
    public let sthanaDetails: ShadbalaSthana
    public let dig: Double
    public let kaalaDetails: ShadbalaTimeComponents
    public let chesta: Double
    public let naisargika: Double
    public let drig: Double
    public let minimumRequired: Double
    public let rank: Int
    public var sthana: Double { sthanaDetails.total }
    public var kaala: Double { kaalaDetails.total }
    public var total: Double { sthana + dig + kaala + chesta + naisargika + drig }
    public var rupas: Double { total / 60 }
    public var requiredRatio: Double { total / minimumRequired }
    public var id: String { planet }
}

public enum Shadbala {
    public static let planets = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
    public static let minimumRequired: [String: Double] = [
        "Sunce": 390, "Mjesec": 360, "Mars": 300, "Merkur": 420,
        "Jupiter": 390, "Venera": 330, "Saturn": 300
    ]

    /// The confirmed PL9 convention rounds the natural percentages to one
    /// decimal before converting them to virupas: e.g. Mars 28.6% = 17.16.
    public static let naisargika: [String: Double] = {
        let sevenths: [Double] = [7, 6, 2, 3, 4, 5, 1]
        return Dictionary(uniqueKeysWithValues: zip(planets, sevenths).map { name, weight in
            let percentage = (weight / 7 * 1000).rounded() / 10
            return (name, percentage * 60 / 100)
        })
    }()

    public static func calculate(
        chart: Chart, latitude: Double, longitude: Double,
        timeConvention: EphemerisTimeConvention = .currentSwiss
    ) throws -> [ShadbalaRow] {
        try validate(chart: chart)
        guard latitude.isFinite, longitude.isFinite, latitude > -90, latitude < 90,
              (-180...180).contains(longitude) else {
            throw ShadbalaError.invalidInput("Shadbala zahtijeva valjane zemljopisne koordinate.")
        }
        let sthanaValues = try sthana(chart: chart)
        let cusps = try Ephemeris.sripatiCusps(julianDay: chart.julianDay, latitude: latitude,
                                               longitude: longitude, timeConvention: timeConvention)
        let digValues = try dig(chart: chart, houseCusps: cusps)
        let timeValues = try ShadbalaTimeStrength.calculate(
            chart: chart, latitude: latitude, longitude: longitude, timeConvention: timeConvention,
            sthana: sthanaValues.mapValues(\.total), dig: digValues
        )
        let motionValues = try ShadbalaMotionStrength.calculate(
            chart: chart, latitude: latitude, longitude: longitude, timeConvention: timeConvention,
            timeStrength: timeValues
        )
        let drigValues = try drig(positions: chart.positions)
        var initial: [ShadbalaRow] = []
        for name in planets {
            guard let sthana = sthanaValues[name], sthana.total.isFinite else {
                throw ShadbalaError.missingComponent(planet: name, component: "Sthana Bala")
            }
            guard let dig = digValues[name], dig.isFinite else {
                throw ShadbalaError.missingComponent(planet: name, component: "Dig Bala")
            }
            guard let time = timeValues[name], time.total.isFinite else {
                throw ShadbalaError.missingComponent(planet: name, component: "Kaala Bala")
            }
            guard let motion = motionValues[name], motion.isFinite else {
                throw ShadbalaError.missingComponent(planet: name, component: "Chesta Bala")
            }
            guard let drig = drigValues[name], drig.isFinite else {
                throw ShadbalaError.missingComponent(planet: name, component: "Drig Bala")
            }
            let row = ShadbalaRow(planet: name, sthanaDetails: sthana, dig: dig, kaalaDetails: time,
                                  chesta: motion, naisargika: naisargika[name]!, drig: drig,
                                  minimumRequired: minimumRequired[name]!, rank: 0)
            guard row.total.isFinite else {
                throw ShadbalaError.invalidInput("Ukupna Shadbala izlazi iz numeričkog raspona.")
            }
            initial.append(row)
        }
        let ranks = printedRanks(requiredRatios: initial.map(\.requiredRatio))
        let tropical = try Ephemeris.tropicalPositions(julianDay: chart.julianDay, timeConvention: timeConvention)
        let warValues = try yuddha(positions: chart.positions,
                                  tropicalLatitudes: tropical.mapValues(\.latitude),
                                  totals: Dictionary(uniqueKeysWithValues: initial.map { ($0.planet, $0.total) }))
        return initial.enumerated().map { index, row in
            let time = row.kaalaDetails
            let finalTime = ShadbalaTimeComponents(
                nataUnnata: time.nataUnnata, paksha: time.paksha, tribhaga: time.tribhaga,
                varsha: time.varsha, maasa: time.maasa, vaara: time.vaara, hora: time.hora,
                ayana: time.ayana, yuddha: warValues[row.planet]!
            )
            return ShadbalaRow(planet: row.planet, sthanaDetails: row.sthanaDetails, dig: row.dig,
                         kaalaDetails: finalTime, chesta: row.chesta, naisargika: row.naisargika,
                         drig: row.drig, minimumRequired: row.minimumRequired, rank: ranks[index])
        }
    }

    /// PL9's printed SB pages rank ratios rounded to two decimal places by
    /// selecting the first remaining maximum and swapping it into place.
    /// The swap can reverse later ties; a stable sort would differ. This
    /// changes rank only, never the ratio or any strength calculation.
    static func printedRanks(requiredRatios: [Double]) -> [Int] {
        var remaining = requiredRatios.enumerated().map { (index: $0.offset, value: ($0.element * 100).rounded() / 100) }
        var result = [Int](repeating: 0, count: remaining.count)
        for place in remaining.indices {
            var strongest = place
            for candidate in remaining.indices.dropFirst(place + 1) {
                if remaining[candidate].value > remaining[strongest].value { strongest = candidate }
            }
            remaining.swapAt(place, strongest)
            result[remaining[place].index] = place + 1
        }
        return result
    }

    /// PL9's Yuddha row is a second pass over full, unmodified SB totals.
    /// It is displayed with Kaala details but excluded from Kaala and total.
    /// The last opponent in canonical Mars...Saturn order within strictly
    /// one degree is used. Venus wins; otherwise the northern planet wins.
    static func yuddha(
        positions: [String: PlanetPosition], tropicalLatitudes: [String: Double], totals: [String: Double]
    ) throws -> [String: Double] {
        try validatePositions(positions)
        let eligible = ["Mars", "Merkur", "Jupiter", "Venera", "Saturn"]
        for name in eligible {
            guard let latitude = tropicalLatitudes[name], latitude.isFinite, (-90...90).contains(latitude),
                  let total = totals[name], total.isFinite else {
                throw ShadbalaError.missingComponent(planet: name, component: "Yuddha Bala")
            }
        }
        var values = Dictionary(uniqueKeysWithValues: planets.map { ($0, 0.0) })
        for name in eligible {
            let opponents = eligible.filter {
                $0 != name && abs(Astro.signedDifference(positions[name]!.longitude - positions[$0]!.longitude)) < 1
            }
            guard let opponent = opponents.last else { continue }
            let magnitude = abs(totals[name]! - totals[opponent]!)
            let sign: Double
            if name == "Venera" { sign = 1 }
            else if opponent == "Venera" { sign = -1 }
            else if tropicalLatitudes[name]! == tropicalLatitudes[opponent]! {
                throw ShadbalaError.unsupported("Yuddha Bala nije potvrđena za točno jednake ekliptičke širine planeta \(name) i \(opponent).")
            } else { sign = tropicalLatitudes[name]! > tropicalLatitudes[opponent]! ? 1 : -1 }
            values[name] = sign * magnitude
        }
        return values
    }

    public static func sthana(chart: Chart) throws -> [String: ShadbalaSthana] {
        try validate(chart: chart)
        return Dictionary(uniqueKeysWithValues: planets.map { name in
            let position = chart.positions[name]!
            let rashi = position.signIndex
            let navamsa = vargaSign(longitude: position.longitude, division: 9)
            let wantsEven = name == "Mjesec" || name == "Venera"
            let rashiFavoured = (rashi % 2 == 1) == wantsEven
            let navamsaFavoured = (navamsa % 2 == 1) == wantsEven
            let house = Astro.house(sign: rashi, ascendantSign: chart.ascendantSign)
            let kendra: Double
            switch (house - 1) % 3 {
            case 0: kendra = 60
            case 1: kendra = 30
            default: kendra = 15
            }
            let decan = min(Int(position.degree / 10), 2)
            let decanPlanets = [["Sunce", "Mars", "Jupiter"], ["Merkur", "Saturn"], ["Mjesec", "Venera"]]
            let value = ShadbalaSthana(
                uchcha: PlanetDignity.uchcha(planet: name, longitude: position.longitude),
                saptaVargaja: saptaVargaja(planet: name, positions: chart.positions),
                ojhayugma: (rashiFavoured ? 15 : 0) + (navamsaFavoured ? 15 : 0),
                kendradi: kendra, drekkana: decanPlanets[decan].contains(name) ? 15 : 0
            )
            return (name, value)
        })
    }

    /// Dig Bala uses the actual four cardinal midpoints. Equal houses formed
    /// by adding 90 degrees to the ascendant are not substituted for the MC.
    public static func dig(chart: Chart, houseCusps: [Double]) throws -> [String: Double] {
        try validate(chart: chart)
        guard houseCusps.count == 12, houseCusps.allSatisfy({ $0.isFinite && (0..<360).contains($0) }) else {
            throw ShadbalaError.invalidInput("Dig Bala zahtijeva svih 12 valjanih vrhova kuća.")
        }
        let zeroHouse = ["Sunce": 3, "Mjesec": 9, "Mars": 3, "Merkur": 6,
                         "Jupiter": 6, "Venera": 9, "Saturn": 0]
        return Dictionary(uniqueKeysWithValues: planets.map { name in
            let separation = abs(Astro.signedDifference(chart.positions[name]!.longitude - houseCusps[zeroHouse[name]!]))
            return (name, separation / 3)
        })
    }

    /// Confirmed PL9 preferences: Mercury is malefic when associated with a
    /// malefic; Jupiter and Mercury have full weight, the other planets 1/4.
    public static func drig(positions: [String: PlanetPosition]) throws -> [String: Double] {
        try validatePositions(positions)
        let mercuryMalefic = try ShadbalaTimeStrength.isMercuryMalefic(positions: positions)
        let waxingMoon = Astro.normalize(positions["Mjesec"]!.longitude - positions["Sunce"]!.longitude) < 180
        var benefics: Set<String> = ["Jupiter", "Venera"]
        if waxingMoon { benefics.insert("Mjesec") }
        if !mercuryMalefic { benefics.insert("Merkur") }
        var result: [String: Double] = [:]
        for target in planets {
            var sum = 0.0
            for source in planets where source != target {
                let directed = Astro.normalize(positions[target]!.longitude - positions[source]!.longitude)
                let value = directedAspectStrength(planet: source, angle: directed)
                let weight = source == "Jupiter" || source == "Merkur" ? 1.0 : 0.25
                sum += (benefics.contains(source) ? 1 : -1) * weight * value
            }
            result[target] = sum
        }
        return result
    }

    private static func validate(chart: Chart) throws {
        guard chart.julianDay.isFinite, chart.ascendantLongitude.isFinite,
              (0..<360).contains(chart.ascendantLongitude) else {
            throw ShadbalaError.invalidInput("Shadbala zahtijeva konačan trenutak i ascendent.")
        }
        try validatePositions(chart.positions)
    }

    private static func validatePositions(_ positions: [String: PlanetPosition]) throws {
        for name in planets {
            guard let position = positions[name] else { throw ShadbalaError.missingPlanet(name) }
            guard position.name == name, position.longitude.isFinite, position.speed.isFinite,
                  (0..<360).contains(position.longitude) else {
                throw ShadbalaError.invalidInput("Shadbala: nevaljan položaj ili brzina planeta \(name).")
            }
        }
    }

    private static func saptaVargaja(planet: String, positions: [String: PlanetPosition]) -> Double {
        return [1, 2, 3, 7, 9, 12, 30].reduce(0) { result, division in
            result + saptaVargajaContribution(planet: planet, positions: positions, division: division)
        }
    }

    /// PL9 compatibility follows the published algorithm description in
    /// rhuan28/ganaka, commit 08589fa0, docs/spec/strengths/shadbala.md and
    /// docs/spec/corrections.md (19). In particular, the zero award for the
    /// Moon at 0...3 degrees Taurus is a reproduced PL9 defect, not a general
    /// rule of planetary dignity. Inputs have already been validated by sthana.
    static func saptaVargajaContribution(
        planet: String, positions: [String: PlanetPosition], division: Int
    ) -> Double {
        let longitude = positions[planet]!.longitude
        let sign = vargaSign(longitude: longitude, division: division)
        if division == 1 {
            if isMoolatrikona(planet: planet, longitude: longitude) { return 45 }
            if planet == "Mjesec", sign == 1 { return 0 }
        }
        let lord = Astro.signLords[sign]
        if lord == planet { return 30 }
        let natural = PlanetDignity.friends[planet, default: []].contains(lord) ? 1
            : (PlanetDignity.enemies[planet, default: []].contains(lord) ? -1 : 0)
        // Temporary friendship comes from the Rashi chart, not recomputed
        // separately in each division.
        let distance = (positions[lord]!.signIndex - positions[planet]!.signIndex + 12) % 12
        let temporary = [1, 2, 3, 9, 10, 11].contains(distance) ? 1 : -1
        switch natural + temporary {
        case 2: return 22.5
        case 1: return 15
        case 0: return 7.5
        case -1: return 3.75
        default: return 1.875
        }
    }

    /// Private PL9 Shadbala divisions; D3 is Parashari, not Tajika faces.
    /// The documented PL9 endpoint rules are intentional: D2 at exactly 15
    /// degrees of an odd sign yields Virgo, and D30 endpoints close the
    /// preceding segment (ganaka 08589fa0, docs/spec/vargas.md).
    static func vargaSign(longitude: Double, division: Int) -> Int {
        let sign = Int(longitude / 30)
        let degree = longitude - Double(sign) * 30
        switch division {
        case 1: return sign
        case 2:
            if sign % 2 == 0, degree == 15 { return 5 }
            return sign % 2 == 0 ? (degree < 15 ? 4 : 3) : (degree < 15 ? 3 : 4)
        case 3: return (sign + min(Int(degree / 10), 2) * 4) % 12
        case 7: return (sign + (sign % 2 == 0 ? 0 : 6) + min(Int(degree / (30.0 / 7)), 6)) % 12
        case 9: return Int(longitude / (30.0 / 9)) % 12
        case 12: return (sign + min(Int(degree / 2.5), 11)) % 12
        case 30:
            if sign % 2 == 0 {
                if degree <= 5 { return 0 }
                if degree <= 10 { return 10 }
                if degree <= 18 { return 8 }
                if degree <= 25 { return 2 }
                return 6
            }
            if degree <= 5 { return 1 }
            if degree <= 12 { return 5 }
            if degree <= 20 { return 11 }
            if degree <= 25 { return 9 }
            return 7
        default: preconditionFailure("Unsupported internal Shadbala division")
        }
    }

    private static func isMoolatrikona(planet: String, longitude: Double) -> Bool {
        let sign = Int(longitude / 30), degree = longitude.truncatingRemainder(dividingBy: 30)
        switch planet {
        case "Sunce": return sign == 4 && degree > 0 && degree < 20
        case "Mjesec": return sign == 1 && degree > 3 && degree < 30
        case "Mars": return sign == 0 && degree > 0 && degree < 12
        case "Merkur": return sign == 5 && degree > 15 && degree < 20
        case "Jupiter": return sign == 8 && degree > 0 && degree < 10
        case "Venera": return sign == 6 && degree > 0 && degree < 15
        case "Saturn": return sign == 10 && degree > 0 && degree < 20
        default: return false
        }
    }

    /// Directed Parashari sphuta-drishti in virupas, including Mars/Jupiter/
    /// Saturn special intervals. Angles are normalized before this internal call.
    /// The special-peak slopes and closed endpoints follow the PL9 comparison
    /// description (ganaka 08589fa0, docs/spec/strengths/aspects.md).
    static func directedAspectStrength(planet: String, angle: Double) -> Double {
        var value: Double
        switch angle {
        case ..<30: value = 0
        case ..<60: value = (angle - 30) / 2
        case ..<90: value = angle - 45
        case ..<120: value = (120 - angle) / 2 + 30
        case ..<150: value = 150 - angle
        case ..<180: value = 2 * (angle - 150)
        case ..<300: value = (300 - angle) / 2
        default: value = 0
        }
        switch planet {
        case "Mars":
            if (60..<90).contains(angle) { value = 1.5 * (angle - 60) + 15 }
            else if (90..<120).contains(angle) { value = 150 - angle }
            else if (180..<210).contains(angle) { value = 60 }
            else if (210..<240).contains(angle) { value = 270 - angle }
        case "Jupiter":
            if (90..<120).contains(angle) { value = 45 + (angle - 90) / 2 }
            else if (120...150).contains(angle) { value = 180 - angle }
            else if (210..<240).contains(angle) { value = 45 + (angle - 210) / 2 }
            else if (240...270).contains(angle) { value = 300 - angle }
        case "Saturn":
            if (30..<60).contains(angle) { value = 2 * (angle - 30) }
            else if (60..<90).contains(angle) { value = 90 - angle / 2 }
            else if (240..<270).contains(angle) { value = angle - 210 }
            else if (270..<300).contains(angle) { value = 2 * (300 - angle) }
        default: break
        }
        return value
    }
}
