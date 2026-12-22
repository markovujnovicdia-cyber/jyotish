import Foundation

/// Hāyanaratna 8.4, Yādava. The first role belongs to the annual ascendant.
public enum MasaLord {
    public static func calculate(natalAscendantSign: Int, annualLord: String?,
                                  munthaSign: Int, chart: Chart,
                                  isDaytime: Bool,
                                  convention: VarsheshwaraConvention = .signAspect,
                                  panchavargiyaConvention: PanchavargiyaConvention = .legacyPython) throws -> VarsheshwaraResult {
        guard (0..<12).contains(natalAscendantSign), (0..<12).contains(munthaSign) else {
            throw TajikaError.invalidSign
        }
        guard chart.ascendantLongitude.isFinite, (0..<360).contains(chart.ascendantLongitude) else {
            throw TajikaError.invalidCoordinate
        }
        let electionIsDay = convention == .parasharaLight ? try Varsheshwara.parasharaLightDaytime(chart: chart) : isDaytime
        let luminaryName = electionIsDay ? "Sunce" : "Mjesec"
        guard let luminary = chart.positions[luminaryName] else {
            throw TajikaError.missingPlanet(luminaryName)
        }
        guard luminary.longitude.isFinite, (0..<360).contains(luminary.longitude) else {
            throw TajikaError.invalidCoordinate
        }
        var definitions = [
            ("Varsha Lagna Pati", Astro.signLords[natalAscendantSign]),
            ("Muntha Pati", Astro.signLords[munthaSign]),
            ("Masa Lagna Pati", Astro.signLords[chart.ascendantSign]),
            ("Dina-Ratri Pati", Astro.signLords[luminary.signIndex]),
            ("Tri-Rashi Pati", (electionIsDay ? Varsheshwara.triplicityDay : Varsheshwara.triplicityNight)[chart.ascendantSign])
        ]
        if let annualLord {
            guard Tajika.planets.contains(annualLord) else { throw TajikaError.invalidPlanet(annualLord) }
            if convention != .parasharaLight { definitions.append(("Varshesha", annualLord)) }
        }
        return try Varsheshwara.evaluate(definitions: definitions, chart: chart, convention: convention,
                                         panchavargiyaConvention: panchavargiyaConvention)
    }
}
