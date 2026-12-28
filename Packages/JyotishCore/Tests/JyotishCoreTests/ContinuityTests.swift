import Foundation
import XCTest
import JyotishCore

/// Fixed synthetic input. Expected output captured with Swift 6.0.3 on Linux,
/// git revision 67fd40b. This checks continuity, not an independent ephemeris.
final class ContinuityTests: XCTestCase {
    private func compare(_ actual: [Double], _ expected: [Double], accuracy: Double, line: UInt = #line) {
        XCTAssertEqual(actual.count, expected.count, line: line)
        for (index, pair) in zip(actual, expected).enumerated() {
            XCTAssertEqual(pair.0, pair.1, accuracy: accuracy, "index \(index)", line: line)
        }
    }

    func testNatalSolarAndPeriodsMatchPreviousRelease() throws {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "2000-01-01T12:00:00Z"))
        let review = try XCTUnwrap(ISO8601DateFormatter().date(from: "2025-08-01T12:00:00Z"))
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Zagreb"))
        let lat = 45.81, lon = 15.98
        let natal = try Ephemeris.chart(date: birth, latitude: lat, longitude: lon)
        let bodies = try Astro.planetOrder.map { try XCTUnwrap(natal.positions[$0]) }
        XCTAssertEqual(natal.ascendantLongitude, 23.338976999125894, accuracy: 1e-8)
        compare(bodies.map(\.longitude), [
            256.51569618387066, 199.47052896032176, 304.1100800397597, 248.0360545601376,
            1.399864692922785, 217.7125658968576, 16.54244100917037, 101.18742357058703, 281.18742357058704
        ], accuracy: 1e-8)
        compare(bodies.map(\.speed), [
            1.0193939443767452, 12.021263924156761, 0.7756338201927667, 1.5562179060165728, 0.04072104937965858,
            1.209002898927376, -0.019985174898708685, -0.052992019727111754, -0.052992019727111754
        ], accuracy: 5e-8)
        let rows = try Shadbala.calculate(chart: natal, latitude: lat, longitude: lon)
        compare(rows.map(\.total), [
            507.50190519214215, 372.14022639970085, 394.144243655921, 460.4149716341086,
            525.8071292796778, 353.1831602746489, 240.52469059329806
        ], accuracy: 1e-5)

        let solar = try Annual.calculate(birthDate: birth, latitude: lat, longitude: lon, year: 2025, birthTimeZone: zone)
        XCTAssertEqual(solar.returnDate.timeIntervalSince1970, 1735681844.7422862, accuracy: 0.001)
        XCTAssertEqual(solar.nextReturnDate.timeIntervalSince1970, 1767239925.6453304, accuracy: 0.001)
        let sun = try XCTUnwrap(natal.positions["Sunce"])
        let months = try Annual.masa(natalSunLongitude: sun.longitude, annualJulianDay: solar.chart.julianDay,
                                     latitude: lat, longitude: lon, annualContext: solar)
        XCTAssertEqual(months.map(\.monthNumber), Array(1...12))
        compare(months.map(\.chart.julianDay), [
            2460676.4102400728, 2460705.8780998136, 2460735.576090083, 2460765.701102188,
            2460796.3430869705, 2460827.455124221, 2460858.8578627743, 2460890.285880785,
            2460921.465987784, 2460952.19864499, 2460982.4119905992, 2461012.1737835174
        ], accuracy: 1e-8)

        let moon = try XCTUnwrap(natal.positions["Mjesec"])
        let vim = try Dasha.currentFiveLevels(moonLongitude: moon.longitude, birthDate: birth,
                                              elapsedFraction: Dasha.lunarTimeFraction(chart: natal), at: review)
        XCTAssertEqual(vim.map(\.lord), ["Saturn", "Venera", "Saturn", "Saturn", "Merkur"])
        // A single ULP of the lunar crossing JD can move a decades-long
        // Vimshottari period by ~0.3 s on another floating-point platform.
        compare(vim.map(\.start.timeIntervalSince1970), [
            1474374562.847275, 1689229222.847275, 1753352512.847275, 1753352512.847275, 1753749177.391025
        ], accuracy: 1)
        compare(vim.map(\.end.timeIntervalSince1970), [
            2073968962.847275, 1789161622.847275, 1769175142.847275, 1755857762.597275, 1754104087.772275
        ], accuracy: 1)

        let mudda = try Dasha.historicalMudda(natal: natal, annual: solar)
        XCTAssertEqual(mudda.map(\.lord), [
            "Mjesec", "Mars", "Rahu", "Jupiter", "Saturn", "Merkur", "Ketu", "Venera", "Sunce", "Mjesec"
        ])
        XCTAssertEqual(mudda.first?.start, solar.returnDate)
        XCTAssertEqual(mudda.dropFirst().map(\.start), mudda.dropLast().map(\.end))
        compare(mudda.map(\.end.timeIntervalSince1970), [
            1735787054.5068722, 1737627942.5595503, 1742361654.6950073, 1746569398.8154132,
            1751566094.9583952, 1756036823.0863261, 1757877711.1390042, 1763137391.2895112,
            1764715295.3346632, 1767239925.6453304
        ], accuracy: 0.01)
    }
}
