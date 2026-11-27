import Foundation

/// PL9's UT-based Lagna/MC and Sripati house middles. These do not change
/// whole-sign lordship or silently replace physical sunrise coordinates.
public struct ParasharaLightHouseAngles: Equatable, Sendable {
    public let ascendant: Double
    public let midheaven: Double
    public let sripatiMidpoints: [Double]
}

/// Independent mathematical implementation of the PL9 compatibility formulas
/// described by the unaffiliated Ganaka comparison, commit
/// 08589fa0c0b2b75bb4c99303016f1c651f610035, docs/spec/lagna.md and houses.md.
/// The constants are astronomical algorithm coefficients, not offsets fitted
/// to a user chart. PL9's two documented nutation-series coefficient variants
/// are retained. This is not a claim of an official vendor bibliography.
public enum ParasharaLightAngles {
    public static func calculate(julianDay: Double, latitude: Double, longitude: Double,
                                  meanLahiriAyanamsha: Double) throws -> ParasharaLightHouseAngles {
        guard julianDay.isFinite, (2_378_496.5..<2_597_641.5).contains(julianDay),
              latitude.isFinite, longitude.isFinite, abs(latitude) < 90, abs(longitude) <= 180,
              meanLahiriAyanamsha.isFinite, (0..<360).contains(meanLahiriAyanamsha) else {
            throw EphemerisError.invalidCoordinates
        }
        let t = (julianDay - 2_451_545) / 36_525
        let t2 = t * t, t3 = t2 * t
        let obliquity = 23.4392911111 + (-46.815 * t - 0.00059 * t2 + 0.001813 * t3) / 3600
        // The ecliptic/horizon intersection is not uniquely defined in this
        // implementation at and beyond the polar-circle limit.
        guard abs(latitude) < 90 - obliquity else {
            throw EphemerisError.calculation("PL9 geometrija kuća nije dostupna na ovoj zemljopisnoj širini.")
        }
        let node = 125.04452 - 1934.136261 * t + 0.0020708 * t2 + t3 / 450_000
        let sunMeanLongitude = 280.4665 + 36_000.7698 * t
        let moonMeanLongitude = 218.3165 + 481_267.8813 * t
        let shortNutation = -17.2 * sine(node) - 1.322 * sine(2 * sunMeanLongitude)
            - 0.23 * sine(2 * moonMeanLongitude) + 0.21 * sine(2 * node)
        let greenwich = 280.46061837 + 360.98564736629 * (julianDay - 2_451_545)
            + 0.000387933 * t2 - t3 / 38_710_000
        let sidereal = Astro.normalize(greenwich + shortNutation * cosine(obliquity) / 3600 + longitude)

        let sunAnomaly = 357.52772 + 35_999.05034 * t - 0.0001603 * t2 - t3 / 300_000
        let moonAnomaly = 134.96298 + 477_198.867398 * t + 0.0086972 * t2 + t3 / 56_250
        let elongation = 297.85036 + 445_267.11148 * t - 0.0019142 * t2 + t3 / 189_474
        // PL9 uses the Moon-anomaly T² coefficient in this latitude argument.
        let latitudeArgument = 93.27191 + 483_202.017538 * t + 0.0086972 * t2 + t3 / 327_270
        let arguments = [
            node, 2 * latitudeArgument - 2 * elongation + 2 * node,
            2 * latitudeArgument + 2 * node, 2 * node, sunAnomaly, moonAnomaly,
            sunAnomaly + 2 * latitudeArgument - 2 * elongation + 2 * node,
            2 * latitudeArgument + node, moonAnomaly + 2 * latitudeArgument + 2 * node,
            -sunAnomaly + 2 * latitudeArgument - 2 * elongation + 2 * node,
            moonAnomaly - 2 * elongation, 2 * latitudeArgument - 2 * elongation + node,
            -moonAnomaly + 2 * latitudeArgument + 2 * node
        ]
        let coefficients = [
            -171_996 - 174.2 * t, -13_187 - 1.6 * t, -2274 - 0.02 * t,
            2062 + 0.2 * t, 1426 - 3.4 * t, 712 + 0.1 * t, -517 + 1.2 * t,
            -386 - 0.4 * t, -301, 217 - 0.5 * t, -158, 129 + 0.1 * t, 123
        ]
        let longNutation = zip(arguments, coefficients).reduce(0.0) { $0 + sine($1.0) * $1.1 } / 10_000
        let correction = longNutation / 3600 + meanLahiriAyanamsha - 0.1382 / 3600
        let ascendant = Astro.normalize(atan2(cosine(sidereal),
            -(sine(sidereal) * cosine(obliquity) + tan(radians(latitude)) * sine(obliquity))) * 180 / .pi - correction)
        let midheaven = Astro.normalize(atan2(sine(sidereal), cosine(sidereal) * cosine(obliquity)) * 180 / .pi - correction)
        return ParasharaLightHouseAngles(ascendant: ascendant, midheaven: midheaven,
                                         sripatiMidpoints: sripatiMidpoints(ascendant: ascendant, midheaven: midheaven))
    }

    private static func sripatiMidpoints(ascendant: Double, midheaven: Double) -> [Double] {
        let lowerMeridian = Astro.normalize(midheaven + 180)
        let ascendingThird = Astro.normalize(ascendant - midheaven) / 3
        let descendingThird = Astro.normalize(lowerMeridian - ascendant) / 3
        var middles = [Double](repeating: 0, count: 12)
        middles[0] = ascendant
        middles[1] = Astro.normalize(ascendant + descendingThird)
        middles[2] = Astro.normalize(ascendant + 2 * descendingThird)
        middles[3] = lowerMeridian
        middles[9] = midheaven
        middles[10] = Astro.normalize(midheaven + ascendingThird)
        middles[11] = Astro.normalize(midheaven + 2 * ascendingThird)
        for index in [0, 1, 2, 10, 11] {
            middles[(index + 6) % 12] = Astro.normalize(middles[index] + 180)
        }
        return middles
    }

    private static func radians(_ value: Double) -> Double { Astro.normalize(value) * .pi / 180 }
    private static func sine(_ value: Double) -> Double { sin(radians(value)) }
    private static func cosine(_ value: Double) -> Double { cos(radians(value)) }
}
