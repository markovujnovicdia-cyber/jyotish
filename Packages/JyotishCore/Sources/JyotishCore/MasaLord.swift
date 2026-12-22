import Foundation

/// Hāyanaratna 8.4, Yādava. The first role belongs to the annual ascendant.
public enum MasaLord {
    public static func calculate(annualAscendantSign: Int,
                                  munthaSign: Int, chart: Chart,
                                  isDaytime: Bool, annualChart: Chart? = nil) throws -> VarsheshwaraResult {
        guard (0..<12).contains(annualAscendantSign), (0..<12).contains(munthaSign) else {
            throw TajikaError.invalidSign
        }
        guard chart.ascendantLongitude.isFinite, (0..<360).contains(chart.ascendantLongitude) else {
            throw TajikaError.invalidCoordinate
        }
        let luminaryName = isDaytime ? "Sunce" : "Mjesec"
        guard let luminary = chart.positions[luminaryName] else {
            throw TajikaError.missingPlanet(luminaryName)
        }
        guard luminary.longitude.isFinite, (0..<360).contains(luminary.longitude) else {
            throw TajikaError.invalidCoordinate
        }
        let definitions = [
            ("Varsha Lagna Pati", Astro.signLords[annualAscendantSign]),
            ("Muntha Pati", Astro.signLords[munthaSign]),
            ("Masa Lagna Pati", Astro.signLords[chart.ascendantSign]),
            ("Dina-Ratri Pati", Astro.signLords[luminary.signIndex]),
            ("Tri-Rashi Pati", (isDaytime ? Varsheshwara.triplicityDay : Varsheshwara.triplicityNight)[chart.ascendantSign])
        ]
        return try Varsheshwara.evaluate(definitions: definitions, chart: chart, prior: annualChart)
    }
}
