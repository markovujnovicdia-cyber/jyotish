import Foundation

/// Monthly election on the monthly chart and its progressed Muntha. The PL9
/// convention uses the same five-office rule as the yearly election. The
/// historical convention retains a separately supplied sixth yearly lord.
/// Public implementation reference for the candidate family:
/// https://github.com/naturalstupid/PyJHora/blob/f8c6de2f54338752bdb667384a8b0ca5791c5bdf/src/jhora/horoscope/transit/tajaka.py#L539
/// This helper does not import that implementation's approximate return dates,
/// candidate-index selection, or implicit Muntha derivation. Callers provide
/// the precise chart and the chosen Muntha sign explicitly. PL9's five-office
/// rule is independently described by rhuan28/ganaka, commit 08589fa0,
/// docs/spec/time/varshaphala.md; its report.ts documents the monthly reuse.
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
            ("Janma Lagna Pati", Astro.signLords[natalAscendantSign]),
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
