import Foundation

/// Planetary tithi rulers, not the deities of the lunar dates.
/// P. V. R. Narasimha Rao, Vedic Astrology: An Integrated Approach,
/// section 1.3.8.1, Table 3, printed p12 (PDF p24).
public enum TithiLord {
    public static func planet(number: Int) throws -> String {
        guard (1...30).contains(number) else {
            throw TithiPraveshaError.invalidInput("Broj tithija mora biti između 1 i 30.")
        }
        // The sequence restarts with each paksha. Purnima (15) is Saturn;
        // Amavasya (30) is explicitly Rahu in the source table.
        if number == 30 { return "Rahu" }
        let sequence = ["Sunce", "Mjesec", "Mars", "Merkur", "Jupiter", "Venera", "Saturn", "Rahu"]
        let numberInPaksha = (number - 1) % 15 + 1
        return sequence[(numberInPaksha - 1) % sequence.count]
    }
}
