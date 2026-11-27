import Foundation

public enum SahamsConvention: String, Codable, Sendable {
    case legacyPython
    /// Correct the Roga operand to Saturn while retaining the other formulas.
    case tajikaRoga
    /// Sripati cusp longitudes with whole-sign house lords and corrected Roga.
    case tajikaSripati
    /// PL9 formula operands and day/night rules for the existing twenty
    /// Sahams, with Sripati midpoints and strict directed-arc containment.
    case parasharaLight
}

/// Twenty numeric saham longitudes, translated from `core/sahams.py`.
/// The legacy profiles retain their original formulas. The explicit PL9
/// profile corrects only these twenty names; it does not add other Sahams.
public enum Sahams {
    public static let order = ["Punya", "Vidya", "Yasha", "Mitra", "Vivaha", "Preeti", "Putra", "Karma", "Vyapara", "Artha", "Labha", "Roga", "Matri", "Pitri", "Bandhu", "Bhratri", "Rajya", "Sastra", "Sraddha", "Paradesa"]

    public static func arc(_ a: Double, _ b: Double, _ c: Double) -> Double {
        let arc = Astro.normalize(a - b)
        let correction = Astro.normalize(c - b) <= arc ? 0.0 : 30.0
        return Astro.normalize(a - b + c + correction)
    }

    public static func calculate(ascendant: Double, positions: [String: PlanetPosition], isDay: Bool,
                                 convention: SahamsConvention = .legacyPython,
                                 houseCusps: [Double]? = nil) throws -> [String: Double] {
        for name in ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn"] {
            guard let position = positions[name], position.longitude.isFinite else {
                throw AnnualError.missingPlanet(name)
            }
        }
        guard ascendant.isFinite else { throw AnnualError.invalidInput("Ascendent mora biti konačan broj.") }
        let usesSripati = convention == .tajikaSripati || convention == .parasharaLight
        if usesSripati {
            guard let houseCusps, houseCusps.count == 12,
                  houseCusps.allSatisfy({ $0.isFinite && (0..<360).contains($0) }) else {
                throw AnnualError.invalidInput("Sripati Sahami zahtijevaju svih 12 valjanih vrhova kuća.")
            }
        }
        let asc = Astro.normalize(ascendant)
        let su = positions["Sunce"]!.longitude
        let mo = positions["Mjesec"]!.longitude
        let ma = positions["Mars"]!.longitude
        let me = positions["Merkur"]!.longitude
        let ju = positions["Jupiter"]!.longitude
        let ve = positions["Venera"]!.longitude
        let sa = positions["Saturn"]!.longitude
        let usesPL9Formulas = convention == .parasharaLight
        func calc(_ a: Double, _ b: Double, _ c: Double? = nil, reverse: Bool = true) -> Double {
            let first = reverse && !isDay ? b : a
            let second = reverse && !isDay ? a : b
            if usesPL9Formulas {
                let reference = c ?? asc
                // The end of the directed B→A arc is excluded in PL9.
                // Keep the historical inclusive `arc` API unchanged.
                let inside = Astro.normalize(reference - second) < Astro.normalize(first - second)
                return Astro.normalize(first - second + reference + (inside ? 0 : 30))
            }
            return arc(first, second, c ?? asc)
        }
        func wholeSignLongitude(_ number: Int) -> Double { Astro.normalize(asc + Double(30 * (number - 1))) }
        func house(_ number: Int) -> Double {
            usesSripati ? houseCusps![number - 1] : wholeSignLongitude(number)
        }
        func lord(_ number: Int) -> Double {
            if usesPL9Formulas {
                // Count signs with integers, so adding house offsets cannot
                // round an ascendant just below a sign boundary into the
                // next sign. A Sripati midpoint's sign is not the lord's sign.
                let sign = (Int(asc / 30) + number - 1) % 12
                return positions[Astro.signLords[sign]]!.longitude
            }
            return positions[Astro.signLords[Int(wholeSignLongitude(number) / 30)]]!.longitude
        }
        let punya = calc(mo, su)
        let vidya = calc(su, mo)
        let sastra = calc(ju, sa, me)
        // Independent implementation of the PL9 mathematical formula facts
        // documented by rhuan28/ganaka at commit 08589fa0, time/varshaphala.md
        // and its Sahams formula table. The legacy branches are preserved.
        return [
            "Punya": punya, "Vidya": vidya, "Yasha": calc(ju, punya),
            "Mitra": calc(ju, punya, ve), "Vivaha": calc(ve, sa, reverse: false),
            "Preeti": usesPL9Formulas ? calc(vidya, punya, reverse: false) : calc(sastra, punya),
            "Putra": calc(ju, mo, reverse: usesPL9Formulas),
            "Karma": calc(ma, me), "Vyapara": calc(ma, usesPL9Formulas ? me : sa, reverse: false),
            "Artha": calc(house(2), lord(2), reverse: false),
            "Labha": calc(house(11), lord(11), reverse: false), "Roga": calc(convention == .legacyPython ? asc : sa, mo),
            "Matri": calc(mo, ve), "Pitri": calc(sa, su), "Bandhu": calc(me, mo, reverse: !usesPL9Formulas),
            "Bhratri": calc(ju, sa, reverse: false), "Rajya": calc(sa, su),
            "Sastra": sastra, "Sraddha": calc(ve, ma, reverse: !usesPL9Formulas),
            "Paradesa": calc(house(9), lord(9), reverse: false)
        ]
    }
}
