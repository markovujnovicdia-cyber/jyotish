import Foundation

/// PL9-compatible cycle/station Chesta. Formula facts were independently
/// implemented from the public specification below, not copied source code.
/// https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/strengths/shadbala.md#cheshta-bala
/// This is a third-party compatibility specification, not vendor literature.
/// The supplied independent sb.pdf validates all seven values at 0.005 virupa.
public enum ShadbalaMotionStrength {
    public static let methodDescription = "PL9 zero/top cycles and bounded daily-station Chesta"

    private struct Series {
        let name: String
        let lastIndex: Int
        let stationDistance: Double
    }
    private static let series = [
        Series(name: "Mars", lastIndex: 113, stationDistance: 30),
        Series(name: "Merkur", lastIndex: 766, stationDistance: 10),
        Series(name: "Jupiter", lastIndex: 222, stationDistance: 55),
        Series(name: "Venera", lastIndex: 152, stationDistance: 21),
        Series(name: "Saturn", lastIndex: 235, stationDistance: 60)
    ]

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
        // Speed signs must include nutation, unlike Swiss sidereal speeds.
        let birthTropical = try Ephemeris.tropicalPositions(julianDay: chart.julianDay,
                                                           timeConvention: timeConvention)
        for item in series {
            try Task.checkCancellation()
            let cycle = try motionCycle(planet: item.name, birthJulianDay: chart.julianDay)
            let before = chart.julianDay < cycle.top
            let station = try stationDate(top: cycle.top, beforeTop: before,
                                          initialDistance: item.stationDistance) { date in
                let values = try Ephemeris.tropicalPositions(julianDay: date, timeConvention: timeConvention)
                guard let speed = values[item.name]?.speed else { throw ShadbalaError.missingPlanet(item.name) }
                return speed
            }
            func sidereal(_ date: Double) throws -> Double {
                let values = try Ephemeris.positions(julianDay: date, timeConvention: timeConvention)
                guard let value = values[item.name]?.longitude else { throw ShadbalaError.missingPlanet(item.name) }
                return value
            }
            guard let birthSpeed = birthTropical[item.name]?.speed else { throw ShadbalaError.missingPlanet(item.name) }
            results[item.name] = try arcStrength(
                zero: sidereal(cycle.zero), top: sidereal(cycle.top), station: sidereal(station),
                birth: chart.positions[item.name]!.longitude, retrograde: birthSpeed <= 0,
                zeroAfterTop: cycle.zero > cycle.top
            )
        }
        return results
    }

    /// Find a supported cycle; unlike the original program's invalid-date
    /// behavior, an out-of-series date is explicitly unavailable, never zero.
    static func motionCycle(planet: String, birthJulianDay: Double) throws -> (zero: Double, top: Double) {
        guard birthJulianDay.isFinite else { throw ShadbalaError.invalidInput("Nevaljan datum Chesta Bale.") }
        guard let item = series.first(where: { $0.name == planet }) else { throw ShadbalaError.missingPlanet(planet) }
        for index in 0...item.lastIndex {
            try Task.checkCancellation()
            let current = try cycleDates(planet: planet, index: index)
            if current.zero < birthJulianDay { continue }
            let topIndex = planet == "Mars" || index == 0 ? index : index - 1
            let top = try cycleDates(planet: planet, index: topIndex).top
            let zeroIndex = birthJulianDay < top ? index - 1 : index
            guard zeroIndex >= 0 else { throw outsideSeries(planet) }
            return (try cycleDates(planet: planet, index: zeroIndex).zero, top)
        }
        throw outsideSeries(planet)
    }

    static func cycleDates(planet: String, index: Int) throws -> (zero: Double, top: Double) {
        guard let item = series.first(where: { $0.name == planet }),
              (0...item.lastIndex).contains(index) else { throw outsideSeries(planet) }
        let k = Double(index)
        switch planet {
        case "Mars":
            let u = 0.8549 * k
            return (2380725 + 779.9307 * k + 8.3717 + 17.4314 * sin(u) - 10.8387 * cos(u),
                    2380350 + 779.9449 * k - 7.9668 - 19.0764 * sin(u) + 16.1501 * cos(u))
        case "Merkur":
            let coefficients: [(Double, Double, Double, Double)] = [
                (-4.363, -6.4117, 6.6144, -0.7605),
                (-3.2831, 6.9952, -3.9994, -5.4142),
                (7.6603, -0.6195, -2.68848, 6.1661)
            ]
            let (a, b, c, d) = coefficients[index % 3]
            let u = 0.09973 * k
            return (2380632 + 115.8775 * k + 4.5231 + a * sin(u) + b * cos(u),
                    2380691 + 115.8776 * k + 3.5036 + c * sin(u) + d * cos(u))
        case "Jupiter":
            return (2380665 + 398.8825 * k + 4.8226 - 3.5836 * sin(0.57776 * k) - 5.5003 * cos(0.57776 * k),
                    2380863 + 398.8815 * k + 6.1374 + 1.3601 * sin(0.5791 * k) - 6.2723 * cos(0.5791 * k))
        case "Venera":
            return (2380469 + 583.9214 * k - 3.1004,
                    2380760 + 583.9210 * k - 2.1953)
        case "Saturn":
            return (2380607 + 378.0963 * k - 8.5965 - 1.4827 * sin(0.2209 * k) + 8.3813 * cos(0.2209 * k),
                    2380792 + 378.0954 * k - 4.4261 - 3.2208 * sin(0.21726 * k) + 2.9859 * cos(0.21726 * k))
        default: throw outsideSeries(planet)
        }
    }

    /// PL9 uses a bounded daily sample, not a root-refined station. Evaluate
    /// the initial guess and at most eleven more dates, retaining the final
    /// sample if no sign change appears within that fixed approximation.
    static func stationDate(top: Double, beforeTop: Bool, initialDistance: Double,
                             speedAt: (Double) throws -> Double) throws -> Double {
        guard top.isFinite, initialDistance.isFinite, initialDistance > 0 else {
            throw ShadbalaError.invalidInput("Nevaljani podaci za traženje planetarne stacionarnosti.")
        }
        var date = top + (beforeTop ? -initialDistance : initialDistance)
        let initialSpeed = try speedAt(date)
        guard initialSpeed.isFinite else { throw ShadbalaError.invalidInput("Nekonačna brzina planeta.") }
        // The station sampler classifies zero with the nonnegative sign;
        // the birth-retrograde branch separately uses speed <= 0 above.
        let positive = initialSpeed >= 0
        let orientation: Double = beforeTop ? 1 : -1
        var previousSpeed = initialSpeed
        for _ in 0..<11 {
            try Task.checkCancellation()
            date += previousSpeed * orientation >= 0 ? 1 : -1
            let speed = try speedAt(date)
            guard speed.isFinite else { throw ShadbalaError.invalidInput("Nekonačna brzina planeta.") }
            if (speed >= 0) != positive { break }
            previousSpeed = speed
        }
        return date
    }

    static func arcStrength(zero: Double, top: Double, station: Double, birth: Double,
                             retrograde: Bool, zeroAfterTop: Bool) throws -> Double {
        guard [zero, top, station, birth].allSatisfy(\.isFinite) else {
            throw ShadbalaError.invalidInput("Chesta Bala zahtijeva konačne dužine ciklusa.")
        }
        let a = Astro.normalize(zero), b = Astro.normalize(top)
        let s = Astro.normalize(station), c = Astro.normalize(birth)
        func forward(_ from: Double, _ to: Double) -> Double { Astro.normalize(to - from) }
        func minimum(_ first: Double, _ second: Double) -> Double { abs(Astro.signedDifference(second - first)) }
        let direct = zeroAfterTop ? forward(s, a) : forward(a, s)
        let total = direct + minimum(b, s)
        var partial = zeroAfterTop ? forward(c, a) : forward(a, c)
        if partial > 300 { partial = 360 - partial }
        if retrograde { partial = direct + minimum(c, s) }
        guard total.isFinite, total > 0, partial.isFinite, partial >= 0 else {
            throw ShadbalaError.unsupported("Chesta Bala nije određena za degenerirani luk planetarnog ciklusa.")
        }
        return 60 * (min(partial, total) / total)
    }

    private static func outsideSeries(_ planet: String) -> ShadbalaError {
        .unsupported("Chesta Bala za planet \(planet) izvan je potvrđenog raspona ciklusa (približno 1806.–2045.).")
    }
    private static func component(_ value: Double?, planet: String, name: String) throws -> Double {
        guard let value else { throw ShadbalaError.missingComponent(planet: planet, component: name) }
        guard value.isFinite, (0...60).contains(value) else {
            throw ShadbalaError.invalidInput("Chesta Bala zahtijeva valjanu \(name) za planet \(planet).")
        }
        return value
    }
}
