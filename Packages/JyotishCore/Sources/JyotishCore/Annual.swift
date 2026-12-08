import Foundation

public enum AnnualError: LocalizedError, Equatable {
    case invalidInput(String)
    case missingPlanet(String)
    case unbracketedSolarReturn
    public var errorDescription: String? {
        switch self {
        case .invalidInput(let message): return message
        case .missingPlanet(let name): return "Nedostaje položaj planeta: \(name)."
        case .unbracketedSolarReturn: return "Solarni povratak nije pronađen unutar provjerenog raspona."
        }
    }
}

public struct AnnualResult: Sendable {
    public let year: Int
    public let returnDate: Date
    public let nextReturnDate: Date
    public let completedYears: Int
    public var lifeYear: Int { completedYears + 1 }
    public let chart: Chart
    public let natalAscendantLongitude: Double
    public let munthaLongitude: Double
    public let munthaSignIndex: Int
    public var munthaLord: String { Astro.signLords[munthaSignIndex] }
    public var munthaSign: String { Astro.signs[munthaSignIndex] }
    public let isDay: Bool
    public let tajikaConvention: TajikaAspectConvention
    public let sahams: [String: Double]
    public let muddaDasha: [DashaPeriod]
    public let natalMoonLongitude: Double
    public let muddaYearConvention: MuddaYearConvention
    public let muddaCoverage: MuddaCoverage
    public let sahamsConvention: SahamsConvention
    public let lunarNodeConvention: LunarNodeConvention
    public let timeConvention: EphemerisTimeConvention
    public let arudhaSign: Int
    public let bhriguBinduLongitude: Double
    public let gulika: GulikaResult?
    public let gulikaError: String?
    public let ithasala: [TajikaRelation]
    public let isarapha: [TajikaRelation]
    public let varsheshwara: VarsheshwaraResult
    public let varsheshwaraConvention: VarsheshwaraConvention
    public let panchavargiyaConvention: PanchavargiyaConvention
}

public struct MasaResult: Sendable, Identifiable {
    public let monthNumber: Int
    public var id: Int { monthNumber }
    /// Exact UTC return instant. Python truncated this display value to a minute.
    public let returnDate: Date
    public let chart: Chart
    /// These require annual context; legacy callers with no context get nil.
    public let munthaLongitude: Double?
    public let monthLord: VarsheshwaraResult?
    public var munthaLord: String? {
        munthaLongitude.map { Astro.signLords[Int($0 / 30)] }
    }
    public let arudhaSign: Int
    public let bhriguBinduLongitude: Double
    public let gulika: GulikaResult?
    public let gulikaError: String?
}

/// Annual and monthly return calculations, ported from the Python source.
/// Lahiri/mean-node ephemeris settings are fixed by `Ephemeris`.
public enum Annual {
    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    /// Retains the Python ±3-day bisection when its endpoints bracket the root.
    /// If the day-28 guess excludes a late-month return, expands the *search*
    /// window. Legacy tolerances remain unchanged; the explicit PL9 precision
    /// profile uses a tighter root so house angles do not inherit time error.
    public static func solarReturn(natalSunLongitude: Double, targetYear: Int, birthMonth: Int, birthDay: Int,
                                   timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Double {
        guard natalSunLongitude.isFinite, (1800...2399).contains(targetYear),
              (1...12).contains(birthMonth), (1...31).contains(birthDay) else {
            throw AnnualError.invalidInput("Datum ili dužina solarnog povratka izvan je podržanog raspona.")
        }
        let components = DateComponents(timeZone: TimeZone(secondsFromGMT: 0), year: targetYear, month: birthMonth, day: min(birthDay, 28), hour: 12)
        guard let guessDate = utcCalendar.date(from: components) else {
            throw AnnualError.invalidInput("Nevaljan datum solarnog povratka.")
        }
        return try findSolarLongitude(targetLongitude: Astro.normalize(natalSunLongitude), guess: Ephemeris.julianDay(date: guessDate), initialWindow: 3, timeConvention: timeConvention)
    }

    private static func findSolarLongitude(targetLongitude: Double, guess: Double, initialWindow: Double, timeConvention: EphemerisTimeConvention) throws -> Double {
        guard targetLongitude.isFinite, guess.isFinite else { throw AnnualError.invalidInput("Nevaljana dužina ili Julijanski dan.") }
        let tolerance = timeConvention == .parasharaLight2000 ? 1e-9 : 1e-6
        func difference(_ jd: Double) throws -> Double {
            Astro.signedDifference(try Ephemeris.sunLongitude(julianDay: jd, timeConvention: timeConvention) - targetLongitude)
        }
        // Clamp search probes to the bundled 1800..<2400 ephemeris range.
        let minimumJD = 2378496.5
        let maximumJD = 2597641.5.nextDown
        var low = max(minimumJD, guess - initialWindow)
        var high = min(maximumJD, guess + initialWindow)
        var dLow = try difference(low)
        var dHigh = try difference(high)
        if abs(dLow) < tolerance { return low }
        if abs(dHigh) < tolerance { return high }
        if !(dLow < 0 && dHigh > 0) {
            low = max(minimumJD, guess - 14)
            high = min(maximumJD, guess + 14)
            dLow = try difference(low)
            dHigh = try difference(high)
            guard dLow < 0 && dHigh > 0 else { throw AnnualError.unbracketedSolarReturn }
        }
        for _ in 0..<60 {
            let middle = (low + high) / 2
            let dMiddle = try difference(middle)
            if abs(dMiddle) < tolerance { return middle }
            if (dLow < 0) == (dMiddle < 0) {
                low = middle
                dLow = dMiddle
            } else {
                high = middle
            }
        }
        let answer = (low + high) / 2
        guard abs(try difference(answer)) < tolerance else { throw AnnualError.unbracketedSolarReturn }
        return answer
    }

    public static func muntha(natalAscendant: Double, completedYears: Int) -> Int {
        let sign = Int(Astro.normalize(natalAscendant) / 30)
        return ((sign + completedYears % 12) % 12 + 12) % 12
    }

    public static func activeYear(birthDate: Date, latitude: Double, longitude: Double, referenceDate: Date, birthTimeZone: TimeZone = TimeZone(secondsFromGMT: 0)!,
                                  timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> Int {
        guard birthDate.timeIntervalSince1970.isFinite, referenceDate.timeIntervalSince1970.isFinite,
              referenceDate >= birthDate else { throw AnnualError.invalidInput("Referentni datum mora biti nakon rođenja.") }
        let natal = try Ephemeris.chart(date: birthDate, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
        guard let sun = natal.positions["Sunce"] else { throw AnnualError.missingPlanet("Sunce") }
        var birthCalendar = utcCalendar
        birthCalendar.timeZone = birthTimeZone
        let birth = birthCalendar.dateComponents([.year, .month, .day], from: birthDate)
        let year = utcCalendar.component(.year, from: referenceDate)
        let start = try solarReturn(natalSunLongitude: sun.longitude, targetYear: year, birthMonth: birth.month!, birthDay: birth.day!, timeConvention: timeConvention)
        return max(Ephemeris.julianDay(date: referenceDate) >= start ? year : year - 1, birth.year!)
    }

    public static func calculate(birthDate: Date, latitude: Double, longitude: Double, year: Int, birthTimeZone: TimeZone = TimeZone(secondsFromGMT: 0)!,
                                 tajikaConvention: TajikaAspectConvention = .legacySignBased,
                                 muddaYearConvention: MuddaYearConvention = .solarReturnInterval,
                                 sahamsConvention: SahamsConvention = .legacyPython,
                                 nodeConvention: LunarNodeConvention = .swissSidereal,
                                 timeConvention: EphemerisTimeConvention = .currentSwiss,
                                 varsheshwaraConvention: VarsheshwaraConvention = .legacyOrb,
                                 panchavargiyaConvention: PanchavargiyaConvention = .legacyPython,
                                 muddaCoverage: MuddaCoverage = .yearInterval) throws -> AnnualResult {
        guard birthDate.timeIntervalSince1970.isFinite, (1800...2398).contains(year) else {
            throw AnnualError.invalidInput("Podržane godine Varshaphale su 1800–2398.")
        }
        var birthCalendar = utcCalendar
        birthCalendar.timeZone = birthTimeZone
        let birth = birthCalendar.dateComponents([.year, .month, .day], from: birthDate)
        guard let birthYear = birth.year, let month = birth.month, let day = birth.day, year >= birthYear else {
            throw AnnualError.invalidInput("Godina Varshaphale mora biti nakon godine rođenja.")
        }
        let natal = try Ephemeris.chart(date: birthDate, latitude: latitude, longitude: longitude, nodeConvention: nodeConvention, timeConvention: timeConvention)
        guard let sun = natal.positions["Sunce"], let moon = natal.positions["Mjesec"] else { throw AnnualError.missingPlanet("Sunce/Mjesec") }
        let jd = try solarReturn(natalSunLongitude: sun.longitude, targetYear: year, birthMonth: month, birthDay: day, timeConvention: timeConvention)
        let nextJD = try solarReturn(natalSunLongitude: sun.longitude, targetYear: year + 1, birthMonth: month, birthDay: day, timeConvention: timeConvention)
        let start = Ephemeris.date(julianDay: jd)
        let end = Ephemeris.date(julianDay: nextJD)
        let chart = try Ephemeris.chart(date: start, latitude: latitude, longitude: longitude, nodeConvention: nodeConvention, timeConvention: timeConvention)
        let age = year - birthYear
        let annualMuntha = try Muntha.annualLongitude(natalAscendant: natal.ascendantLongitude, completedYears: age)
        let munthaSign = Int(annualMuntha / 30)
        let isDay: Bool
        if varsheshwaraConvention == .parasharaLight {
            isDay = try Varsheshwara.parasharaLightDaytime(chart: chart)
        } else {
            isDay = try Ephemeris.isDaytime(julianDay: jd, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
        }
        let arudha = try SpecialPoints.arudha(houseSign: chart.ascendantSign, positions: chart.positions)
        let bhrigu = try SpecialPoints.bhriguBindu(moonLongitude: chart.positions["Mjesec"]!.longitude, rahuLongitude: chart.positions["Rahu"]!.longitude)
        let gulika = optionalGulika(julianDay: jd, date: start, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
        let cusps = (sahamsConvention == .tajikaSripati || sahamsConvention == .parasharaLight)
            ? try Ephemeris.sripatiCusps(julianDay: jd, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
            : nil
        return AnnualResult(
            year: year, returnDate: start, nextReturnDate: end, completedYears: age,
            chart: chart, natalAscendantLongitude: natal.ascendantLongitude,
            munthaLongitude: annualMuntha, munthaSignIndex: munthaSign, isDay: isDay, tajikaConvention: tajikaConvention,
            sahams: try Sahams.calculate(ascendant: chart.ascendantLongitude, positions: chart.positions, isDay: isDay, convention: sahamsConvention, houseCusps: cusps),
            muddaDasha: try Dasha.mudda(natalMoonLongitude: moon.longitude, completedYears: age, start: start, end: end, yearConvention: muddaYearConvention, coverage: muddaCoverage),
            natalMoonLongitude: moon.longitude, muddaYearConvention: muddaYearConvention, muddaCoverage: muddaCoverage,
            sahamsConvention: sahamsConvention, lunarNodeConvention: nodeConvention, timeConvention: timeConvention,
            arudhaSign: arudha, bhriguBinduLongitude: bhrigu, gulika: gulika.result, gulikaError: gulika.error,
            ithasala: try Tajika.ithasala(positions: chart.positions, aspectConvention: tajikaConvention),
            isarapha: try Tajika.isarapha(positions: chart.positions, aspectConvention: tajikaConvention),
            varsheshwara: try Varsheshwara.calculate(natalAscendantSign: natal.ascendantSign, munthaSign: munthaSign, chart: chart, isDaytime: isDay, convention: varsheshwaraConvention, panchavargiyaConvention: panchavargiyaConvention),
            varsheshwaraConvention: varsheshwaraConvention, panchavargiyaConvention: panchavargiyaConvention
        )
    }

    /// The same twelve 30-degree solar entries used by Masa Pravesha, without
    /// constructing the planetary charts. Period navigation uses these exact
    /// roots rather than Gregorian month arithmetic.
    public static func monthlyReturnDates(natalSunLongitude: Double, annualJulianDay: Double,
                                          timeConvention: EphemerisTimeConvention = .currentSwiss) throws -> [Date] {
        try monthlyJulianDays(natalSunLongitude: natalSunLongitude, annualJulianDay: annualJulianDay,
                             timeConvention: timeConvention).map { Ephemeris.date(julianDay: $0) }
    }

    private static func monthlyJulianDays(natalSunLongitude: Double, annualJulianDay: Double,
                                          timeConvention: EphemerisTimeConvention) throws -> [Double] {
        guard natalSunLongitude.isFinite, annualJulianDay.isFinite else {
            throw AnnualError.invalidInput("Nevaljani podaci Masa Praveše.")
        }
        return try (0..<12).map { index in
            try Task.checkCancellation()
            if index == 0 { return annualJulianDay }
            let target = Astro.normalize(natalSunLongitude + Double(index) * 30)
            return try findSolarLongitude(targetLongitude: target,
                guess: annualJulianDay + Double(index) * (365.2425 / 12), initialWindow: 4,
                timeConvention: timeConvention)
        }
    }

    public static func masa(natalSunLongitude: Double, annualJulianDay: Double, latitude: Double, longitude: Double,
                             nodeConvention: LunarNodeConvention = .swissSidereal,
                             timeConvention: EphemerisTimeConvention = .currentSwiss,
                             annualContext: AnnualResult? = nil) throws -> [MasaResult] {
        guard natalSunLongitude.isFinite, annualJulianDay.isFinite else { throw AnnualError.invalidInput("Nevaljani podaci Masa Praveše.") }
        if let annualContext {
            guard abs(annualContext.chart.julianDay - annualJulianDay) <= 1e-8,
                  annualContext.timeConvention == timeConvention,
                  annualContext.lunarNodeConvention == nodeConvention,
                  let annualSun = annualContext.chart.positions["Sunce"],
                  abs(Astro.signedDifference(natalSunLongitude - annualSun.longitude)) <= 1e-6 else {
                throw AnnualError.invalidInput("Mjesečna karta mora koristiti isti godišnji početak i model izračuna.")
            }
        }
        let entries = try monthlyJulianDays(natalSunLongitude: natalSunLongitude,
                                            annualJulianDay: annualJulianDay, timeConvention: timeConvention)
        return try entries.enumerated().map { index, jd in
            let date = Ephemeris.date(julianDay: jd)
            let chart = try Ephemeris.chart(date: date, latitude: latitude, longitude: longitude, nodeConvention: nodeConvention, timeConvention: timeConvention)
            let gulika = optionalGulika(julianDay: jd, date: date, latitude: latitude, longitude: longitude, timeConvention: timeConvention)
            let monthlyMuntha: Double?
            let monthlyLord: VarsheshwaraResult?
            if let annualContext {
                let progressed = try Muntha.progressedLongitude(
                    annualLongitude: annualContext.munthaLongitude,
                    annualStart: annualContext.returnDate, at: date
                )
                monthlyMuntha = progressed
                monthlyLord = try MasaLord.calculate(
                    natalAscendantSign: Int(annualContext.natalAscendantLongitude / 30),
                    annualLord: annualContext.varsheshwara.winner?.planet,
                    munthaSign: Int(progressed / 30), chart: chart,
                    isDaytime: Ephemeris.isDaytime(julianDay: jd, latitude: latitude, longitude: longitude,
                                                   timeConvention: timeConvention),
                    convention: annualContext.varsheshwaraConvention == .parasharaLight ? .parasharaLight : .signAspect,
                    panchavargiyaConvention: annualContext.panchavargiyaConvention
                )
            } else {
                monthlyMuntha = nil
                monthlyLord = nil
            }
            return MasaResult(
                monthNumber: index + 1, returnDate: date, chart: chart,
                munthaLongitude: monthlyMuntha, monthLord: monthlyLord,
                arudhaSign: try SpecialPoints.arudha(houseSign: chart.ascendantSign, positions: chart.positions),
                bhriguBinduLongitude: try SpecialPoints.bhriguBindu(moonLongitude: chart.positions["Mjesec"]!.longitude, rahuLongitude: chart.positions["Rahu"]!.longitude),
                gulika: gulika.result, gulikaError: gulika.error
            )
        }
    }

    private static func optionalGulika(julianDay: Double, date: Date, latitude: Double, longitude: Double,
                                      timeConvention: EphemerisTimeConvention) -> (result: GulikaResult?, error: String?) {
        do {
            return (try SpecialPoints.gulika(julianDay: julianDay, localDate: dateString(date), latitude: latitude, longitude: longitude, timeConvention: timeConvention), nil)
        } catch { return (nil, error.localizedDescription) }
    }

    private static func dateString(_ date: Date) -> String {
        let parts = utcCalendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }
}
