import Foundation

public enum Muntha {
    public static func annualLongitude(natalAscendant: Double, completedYears: Int) throws -> Double {
        guard natalAscendant.isFinite, completedYears >= 0 else {
            throw AnnualError.invalidInput("Muntha zahtijeva konačan natalni ascendent i nenegativan broj navršenih godina.")
        }
        // Reduce the integer first, avoiding overflow for arbitrary callers.
        return Astro.normalize(Astro.normalize(natalAscendant) + Double(completedYears % 12) * 30)
    }

    /// Hāyanaratna 5.1. The first solar month starts at the annual longitude.
    public static func monthlyLongitude(annualLongitude: Double, completedMonths: Int) throws -> Double {
        guard annualLongitude.isFinite, (0...12).contains(completedMonths) else {
            throw AnnualError.invalidInput("Nevaljani podaci za mjesečnu Munthu.")
        }
        return Astro.normalize(Astro.normalize(annualLongitude) + 2.5 * Double(completedMonths))
    }
}
