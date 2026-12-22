import Foundation

/// BPHS 27.18 and 27.24–25. Angles in the same J2000 reference plane.
public enum ShadbalaMotionStrength {
    static func strength(mean: Double, actual: Double, apogee: Double) -> Double {
        let middle = mean + Astro.signedDifference(actual - mean) / 2
        return abs(Astro.signedDifference(apogee - middle)) / 3
    }

    public static func calculate(
        chart: Chart, latitude: Double, longitude: Double,
        timeConvention: EphemerisTimeConvention,
        timeStrength: [String: ShadbalaTimeComponents]
    ) throws -> [String: Double] {
        guard chart.julianDay.isFinite, latitude.isFinite, longitude.isFinite,
              latitude > -90, latitude < 90, (-180...180).contains(longitude) else {
            throw ShadbalaError.invalidInput("Chesta Bala zahtijeva valjan datum i zemljopisne koordinate.")
        }
        for name in Astro.planetOrder.prefix(7) {
            guard let p = chart.positions[name] else { throw ShadbalaError.missingPlanet(name) }
            guard p.name == name, p.longitude.isFinite, (0..<360).contains(p.longitude) else {
                throw ShadbalaError.invalidInput("Chesta Bala zahtijeva konačne položaje sedam planeta.")
            }
        }
        var results = [
            "Sunce": try component(timeStrength["Sunce"]?.ayana, planet: "Sunce", name: "Ayana Bala"),
            "Mjesec": try component(timeStrength["Mjesec"]?.paksha, planet: "Mjesec", name: "Paksha Bala")
        ]
        let angles = try Ephemeris.motionInputs(chart.julianDay)
        guard let sun = angles["Sunce"] else { throw ShadbalaError.missingPlanet("Sunce") }
        for (name, point) in angles where name != "Sunce" {
            let inner = name == "Merkur" || name == "Venera"
            results[name] = strength(mean: inner ? sun.mean : point.mean, actual: point.actual,
                                     apogee: inner ? point.mean : sun.mean)
        }
        return results
    }

    private static func component(_ value: Double?, planet: String, name: String) throws -> Double {
        guard let value else { throw ShadbalaError.missingComponent(planet: planet, component: name) }
        guard value.isFinite, (0...60).contains(value) else {
            throw ShadbalaError.invalidInput("Chesta Bala zahtijeva valjanu \(name) za planet \(planet).")
        }
        return value
    }
}
