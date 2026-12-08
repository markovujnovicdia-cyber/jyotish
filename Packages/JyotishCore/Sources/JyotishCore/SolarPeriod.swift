import Foundation

/// A shared review instant and its containing solar year/month. All dates are
/// absolute instants; timezone affects only the person's birth calendar date.
public struct SolarPeriodSelection: Sendable, Equatable {
    public let referenceDate: Date
    public let year: Int
    public let monthNumber: Int
    public let annualStart: Date
    public let annualEnd: Date
    public let monthStarts: [Date]
}

/// Keeps Varshaphala, Masa and other date-based screens on one period. It does
/// not change any return convention, ephemeris setting or horoscope formula.
public enum SolarPeriod {
    public static func resolve(referenceDate: Date, birthDate: Date,
                               latitude: Double, longitude: Double, birthTimeZone: TimeZone,
                               timeConvention: EphemerisTimeConvention = .parasharaLight2000) throws -> SolarPeriodSelection {
        let birth = try birthData(birthDate: birthDate, latitude: latitude, longitude: longitude,
                                  birthTimeZone: birthTimeZone, timeConvention: timeConvention)
        guard referenceDate.timeIntervalSince1970.isFinite,
              BirthMoment.supportedDates.contains(referenceDate), referenceDate >= birthDate else {
            throw AnnualError.invalidInput("Datum pregleda mora biti nakon rođenja i unutar podržanog raspona.")
        }
        var year = min(2398, max(birth.year, BirthMoment.calendar.component(.year, from: referenceDate)))
        // The birth calendar day may be Jan 1 locally and Dec 31 in UTC.
        // Locate the actual interval rather than trusting either calendar year.
        for _ in 0..<4 {
            try Task.checkCancellation()
            let period = try interval(year: year, birth: birth, timeConvention: timeConvention)
            if referenceDate < period.start && year > birth.year {
                year -= 1
                continue
            }
            if referenceDate >= period.end {
                year += 1
                guard year <= 2398 else {
                    throw AnnualError.invalidInput("Podržane godine Varshaphale su 1800–2398.")
                }
                continue
            }
            let month = period.months.lastIndex(where: { $0 <= referenceDate }).map { $0 + 1 } ?? 1
            return SolarPeriodSelection(referenceDate: referenceDate, year: year, monthNumber: month,
                                        annualStart: period.start, annualEnd: period.end,
                                        monthStarts: period.months)
        }
        throw AnnualError.invalidInput("Solarno razdoblje nije pronađeno za odabrani datum.")
    }

    /// Selecting a year/month moves the same review instant to that solar
    /// month's exact start. A caller may preserve its existing month number
    /// while changing the year; no calendar-day approximation is introduced.
    public static func select(year: Int, monthNumber: Int, birthDate: Date,
                              latitude: Double, longitude: Double, birthTimeZone: TimeZone,
                              timeConvention: EphemerisTimeConvention = .parasharaLight2000) throws -> SolarPeriodSelection {
        let birth = try birthData(birthDate: birthDate, latitude: latitude, longitude: longitude,
                                  birthTimeZone: birthTimeZone, timeConvention: timeConvention)
        guard (birth.year...2398).contains(year), (1...12).contains(monthNumber) else {
            throw AnnualError.invalidInput("Odaberite podržanu godinu i solarni mjesec od 1 do 12.")
        }
        let period = try interval(year: year, birth: birth, timeConvention: timeConvention)
        // The first annual root equals birth mathematically; rounding its
        // numerical solution must never move a review a fraction before birth.
        let date = max(birthDate, period.months[monthNumber - 1])
        guard BirthMoment.supportedDates.contains(date), date < period.end else {
            throw AnnualError.invalidInput("Odabrani solarni mjesec je izvan podržanog raspona datuma.")
        }
        return SolarPeriodSelection(referenceDate: date, year: year, monthNumber: monthNumber,
                                    annualStart: period.start, annualEnd: period.end,
                                    monthStarts: period.months)
    }

    private struct BirthData {
        let year: Int
        let month: Int
        let day: Int
        let sunLongitude: Double
    }

    private static func birthData(birthDate: Date, latitude: Double, longitude: Double,
                                  birthTimeZone: TimeZone, timeConvention: EphemerisTimeConvention) throws -> BirthData {
        guard birthDate.timeIntervalSince1970.isFinite, BirthMoment.supportedDates.contains(birthDate),
              latitude.isFinite, longitude.isFinite, latitude > -90, latitude < 90,
              (-180...180).contains(longitude) else {
            throw AnnualError.invalidInput("Nevaljani podaci rođenja za solarno razdoblje.")
        }
        var local = BirthMoment.calendar
        local.timeZone = birthTimeZone
        let parts = local.dateComponents([.year, .month, .day], from: birthDate)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
              (1800...2398).contains(year) else {
            throw AnnualError.invalidInput("Godina rođenja mora biti između 1800. i 2398.")
        }
        // Solar longitude has no house geometry, so period selection remains
        // usable at the polar latitudes supported by the native Swiss fallback.
        let sun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birthDate),
                                              timeConvention: timeConvention)
        return BirthData(year: year, month: month, day: day, sunLongitude: sun)
    }

    private static func interval(year: Int, birth: BirthData,
                                  timeConvention: EphemerisTimeConvention) throws -> (start: Date, end: Date, months: [Date]) {
        let start = try Annual.solarReturn(natalSunLongitude: birth.sunLongitude,
            targetYear: year, birthMonth: birth.month, birthDay: birth.day, timeConvention: timeConvention)
        let end = try Annual.solarReturn(natalSunLongitude: birth.sunLongitude,
            targetYear: year + 1, birthMonth: birth.month, birthDay: birth.day, timeConvention: timeConvention)
        let months = try Annual.monthlyReturnDates(natalSunLongitude: birth.sunLongitude,
            annualJulianDay: start, timeConvention: timeConvention)
        return (Ephemeris.date(julianDay: start), Ephemeris.date(julianDay: end), months)
    }
}
