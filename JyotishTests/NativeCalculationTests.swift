import XCTest
import JyotishCore
@testable import Jyotish

#if targetEnvironment(macCatalyst)
import CoreGraphics
import SwiftUI
import UIKit

final class MacChartRenderingTests: XCTestCase {
    @MainActor
    func testWidePlanetTableKeepsChartVisible() throws {
        let chart = try Ephemeris.chart(date: Date(timeIntervalSince1970: 946_728_000),
                                        latitude: 45.44, longitude: 16.28)
        for width in [CGFloat(820), 1180] {
            // Omit the system segmented control, which ImageRenderer cannot render.
            let view = ChartDataView(chart: chart, includesLagnaInList: true)
                .environment(\.monitorLayout, true)
                .environment(\.workspaceSize, CGSize(width: width, height: 800))
                .environment(\.colorScheme, .light)
                .padding(20)
                .frame(width: width)
                .background(Color.white)
            // Use a CPU bitmap on the headless Mac runner, which has no Metal device.
            var bitmap: CGContext?
            ImageRenderer(content: view).render { size, draw in
                bitmap = CGContext(data: nil, width: Int(size.width.rounded(.up)),
                    height: Int(size.height.rounded(.up)), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
                if let bitmap { draw(bitmap) }
            }
            let gray = try XCTUnwrap(bitmap)
            gray.flush()
            let pixels = try XCTUnwrap(gray.data).assumingMemoryBound(to: UInt8.self)

            // Both diagonals of the chart must actually be drawn to the left of the table.
            // Count dark pixels on each 45° line independently of the card's vertical offset.
            let half = gray.width / 2
            var rising = [Int](repeating: 0, count: half + gray.height)
            var falling = rising
            for y in 0..<gray.height {
                let row = y * gray.bytesPerRow
                for x in 0..<half where pixels[row + x] < 160 {
                    rising[y + x] += 1
                    falling[y + half - 1 - x] += 1
                }
            }
            let first = rising.max() ?? 0
            let second = falling.max() ?? 0
            print("Chart at \(width) pt: \(gray.width) × \(gray.height), diagonals \(first), \(second)")
            if min(first, second) <= 220 {
                // Include a small contrast map of the fixed test profile in headless CI logs.
                for y in stride(from: 0, to: gray.height - 11, by: 12) {
                    var line = ""
                    for x in stride(from: 0, to: gray.width - 7, by: 8) {
                        var darkest: UInt8 = 255
                        for row in y..<(y + 12) {
                            let offset = row * gray.bytesPerRow + x
                            for index in offset..<(offset + 8) { darkest = min(darkest, pixels[index]) }
                        }
                        line += darkest < 160 ? "#" : darkest < 210 ? "+" : darkest < 240 ? "." : " "
                    }
                    print("Layout |\(line)|")
                }
            }
            if let image = gray.makeImage() {
                let picture = XCTAttachment(image: UIImage(cgImage: image))
                picture.name = "Karta – Mac \(Int(width))"
                picture.lifetime = .keepAlways
                add(picture)
            }
            XCTAssertGreaterThan(first, 220, "Missing chart diagonal at \(width) pt")
            XCTAssertGreaterThan(second, 220, "Missing chart diagonal at \(width) pt")
        }
    }
}
#endif

/// These run inside the iOS test host, including the packaged C library/resources.
final class NativeCalculationTests: XCTestCase {
    func testJ2000ReferenceChartAndMeanNodes() throws {
        let chart = try Ephemeris.chart(
            date: Date(timeIntervalSince1970: 946_728_000),
            latitude: 45.44, longitude: 16.28
        )
        XCTAssertEqual(chart.julianDay, 2_451_545, accuracy: 1e-9)
        XCTAssertEqual(chart.positions.count, 9)
        // Python pyswisseph 2.10.3.2 reference using the identical bundled Swiss files.
        // Flag 65858: SWIEPH | SIDEREAL | SPEED, Lahiri and mean lunar node.
        let sun = try XCTUnwrap(chart.positions["Sunce"])
        let moon = try XCTUnwrap(chart.positions["Mjesec"])
        XCTAssertEqual(sun.longitude, 256.51569618387066, accuracy: 1e-7)
        XCTAssertEqual(moon.longitude, 199.47052896032176, accuracy: 1e-7)
        XCTAssertEqual(chart.ascendantLongitude, 23.42376796443993, accuracy: 1e-7)
        let rahu = try XCTUnwrap(chart.positions["Rahu"])
        let ketu = try XCTUnwrap(chart.positions["Ketu"])
        XCTAssertEqual(Astro.normalize(ketu.longitude - rahu.longitude), 180, accuracy: 1e-10)
        for position in chart.positions.values {
            XCTAssertTrue(position.longitude.isFinite)
            XCTAssertTrue((0..<360).contains(position.longitude))
        }
    }

    func testInvalidCoordinatesAreRejected() {
        XCTAssertThrowsError(try Ephemeris.chart(date: Date(), latitude: 100, longitude: 16))
        XCTAssertThrowsError(try Ephemeris.chart(date: Date(), latitude: .nan, longitude: 16))
        XCTAssertThrowsError(try Ephemeris.chart(date: Date(), latitude: 45, longitude: .infinity))
    }
}

final class BirthInputTests: XCTestCase {
    private func wall(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
        try XCTUnwrap(BirthMoment.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)))
    }

    func testSelectedTimeZoneDeterminesBirthInstant() throws {
        let input = try wall(1985, 11, 4, 1, 15)
        let candidates = try BirthMoment.candidates(wallClock: input, zoneID: "Europe/Zagreb")
        XCTAssertEqual(candidates.count, 1)
        let instant = try XCTUnwrap(candidates.first)
        let expected = try wall(1985, 11, 4, 0, 15)
        XCTAssertEqual(instant.timeIntervalSince1970, expected.timeIntervalSince1970, accuracy: 1e-6)
        XCTAssertEqual(BirthMoment.wallClock(from: instant, zoneID: "Europe/Zagreb"), input)
    }

    func testSkippedAndRepeatedDaylightSavingTimesAreExplicit() throws {
        let skipped = try BirthMoment.candidates(wallClock: wall(2026, 3, 29, 2, 30), zoneID: "Europe/Zagreb")
        XCTAssertTrue(skipped.isEmpty)
        let repeated = try BirthMoment.candidates(wallClock: wall(2026, 10, 25, 2, 30), zoneID: "Europe/Zagreb")
        XCTAssertEqual(repeated.count, 2)
        XCTAssertEqual(try XCTUnwrap(repeated.last).timeIntervalSince(try XCTUnwrap(repeated.first)), 3600, accuracy: 1e-6)
    }

    func testUnknownTimeZoneIsRejected() throws {
        XCTAssertThrowsError(try BirthMoment.candidates(wallClock: wall(2000, 1, 1, 12, 0), zoneID: "Invalid/Zone"))
    }

    @MainActor
    func testPersonPersistenceUpdatesDeletesAndReloads() throws {
        let suite = "JyotishUnitTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PersonStore(defaults: defaults)
        var person = Person(name: "Test record", birthDate: try wall(2000, 1, 1, 11, 0), latitude: 45.44, longitude: 16.28, timeZone: "Europe/Zagreb")
        try store.save(person)
        XCTAssertEqual(store.people.count, 1)
        person.name = "Edited record"
        try store.save(person)
        XCTAssertEqual(store.people.count, 1)
        let reloaded = PersonStore(defaults: defaults)
        XCTAssertEqual(reloaded.people.first?.name, "Edited record")
        try reloaded.delete(person.id)
        XCTAssertTrue(PersonStore(defaults: defaults).people.isEmpty)
    }

    func testExistingPersonRecordsDecodeWithoutBirthPlace() throws {
        let person = Person(name: "Legacy profile", birthDate: try wall(2000, 1, 1, 11, 0), latitude: 45.44, longitude: 16.28, timeZone: "Europe/Zagreb")
        var record = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(person)) as? [String: Any])
        record.removeValue(forKey: "birthPlace")
        let restored = try JSONDecoder().decode(Person.self, from: JSONSerialization.data(withJSONObject: record))
        XCTAssertNil(restored.birthPlace)
        XCTAssertEqual(restored.id, person.id)
        XCTAssertEqual(restored.birthDate, person.birthDate)
        try restored.validate()
    }

    @MainActor
    func testSelectedOfflineCitySurvivesProfileReload() throws {
        let city = try XCTUnwrap(CityCatalog.shared.search("Petrinja").first(where: { $0.id == 3193420 }))
        let suite = "JyotishCityTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let person = Person(name: "City profile", birthDate: try wall(2000, 1, 1, 11, 0), latitude: city.latitude, longitude: city.longitude, timeZone: city.timeZone, birthPlace: city.displayLabel)
        try PersonStore(defaults: defaults).save(person)
        let restored = try XCTUnwrap(PersonStore(defaults: defaults).people.first)
        XCTAssertEqual(restored.birthPlace, city.displayLabel)
        XCTAssertEqual(restored.latitude, city.latitude)
        XCTAssertEqual(restored.longitude, city.longitude)
        XCTAssertEqual(restored.timeZone, "Europe/Zagreb")
        let output = try NativeCalculations.calculate(CalculationRequest(person: restored, kind: .ashtakavarga, year: 2026, referenceDate: Date()))
        XCTAssertEqual(output.ashtakavarga?.total, 337)
    }

    func testAnnualReportConventionsReachApplicationCalculations() throws {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let person = Person(name: "Annual reference", birthDate: birth,
                            latitude: 45.45, longitude: 16.0 + 22.0 / 60.0, timeZone: "Europe/Zagreb")
        let request = CalculationRequest(person: person, kind: .annual, year: 2026, referenceDate: birth)
        let result = try XCTUnwrap(NativeCalculations.calculate(request).annual)
        XCTAssertEqual(result.lunarNodeConvention, .swissSidereal)
        XCTAssertEqual(result.timeConvention, .currentSwiss)
        XCTAssertTrue(result.varsheshwara.candidates.allSatisfy { $0.strengthScore == $0.bala.total })
        XCTAssertEqual(result.patyamsa.periods.first?.start, result.returnDate)
        XCTAssertEqual(result.patyamsa.periods.last?.end, result.nextReturnDate)
        let sun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birth))
        XCTAssertEqual(Astro.signedDifference(result.chart.positions["Sunce"]!.longitude - sun), 0, accuracy: 2e-9)
        XCTAssertEqual(Astro.normalize(result.chart.positions["Ketu"]!.longitude - result.chart.positions["Rahu"]!.longitude), 180, accuracy: 1e-10)
    }

    @MainActor
    func testDamagedRecordIsIsolatedAndRecoverySurvivesRestart() async throws {
        let suite = "JyotishTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let person = Person(name: "Test", birthDate: Date(timeIntervalSince1970: 12345),
            latitude: 45.44, longitude: 16.28, timeZone: "Europe/Zagreb", birthPlace: "Test")
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(person)) as? [String: Any])
        object["biljeska"] = ["tajna": "test"]
        let bytes = try JSONSerialization.data(withJSONObject: [object, ["invalid": true], NSNull()])
        defaults.set(bytes, forKey: "people.v2")
        let store = PersonStore(defaults: defaults)
        XCTAssertEqual(store.people, [person])
        XCTAssertThrowsError(try store.save(person))
        XCTAssertThrowsError(try store.delete(person.id))
        XCTAssertEqual(try JSONDecoder().decode([Person].self, from: store.exportValid()), [person])
        try store.recover()
        for _ in 0..<2 {
            let restored = PersonStore(defaults: defaults)
            XCTAssertEqual(restored.people, [person])
            XCTAssertNil(restored.storageError)
            try restored.save(person)
            let saved = try XCTUnwrap(JSONSerialization.jsonObject(with: restored.exportValid()) as? [[String:Any]])
            XCTAssertEqual(saved.first?["biljeska"] as? [String:String], ["tajna":"test"])
            XCTAssertEqual(defaults.data(forKey: "people.v2"), bytes)
        }
    }

    func testNatalAtEndOfRangeDoesNotRequireAnnualReturn() throws {
        let person = Person(name: "Test", birthDate: BirthMoment.supportedDates.upperBound, latitude: 45, longitude: 16, timeZone: "Europe/Zagreb")
        let result = try NativeCalculations.calculate(.init(person: person, kind: .natal, year: 2398, referenceDate: person.birthDate))
        XCTAssertEqual(result.natal.positions.count, 9)
        XCTAssertNil(result.annual)
    }

    func testClassicalPipelineUsesTheSameReportForAnnualAndFirstMonth() throws {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let person = Person(name: "Annual and monthly reference", birthDate: birth,
                            latitude: 45.45, longitude: 16.0 + 22.0 / 60.0, timeZone: "Europe/Zagreb")
        let annualOutput = try NativeCalculations.calculate(CalculationRequest(
            person: person, kind: .annual, year: 2026, referenceDate: birth
        ))
        let monthlyOutput = try NativeCalculations.calculate(CalculationRequest(
            person: person, kind: .masa, year: 2026, referenceDate: birth
        ))
        let annual = try XCTUnwrap(annualOutput.annual)
        let monthlyAnnual = try XCTUnwrap(monthlyOutput.annual)
        let annualHouses = try XCTUnwrap(annualOutput.bhavas[annual.chart.julianDay]?.layout)
        XCTAssertEqual(annualHouses.houses.count, 12)
        for month in monthlyOutput.months {
            let houses = try XCTUnwrap(monthlyOutput.bhavas[month.chart.julianDay]?.layout)
            XCTAssertEqual(houses.houses[0].middle, month.chart.ascendantLongitude, accuracy: 1e-8)
            if month.monthNumber == 1 { XCTAssertEqual(houses, annualHouses) }
        }
        XCTAssertEqual(annual.timeConvention, .currentSwiss)
        XCTAssertEqual(monthlyAnnual.timeConvention, .currentSwiss)
        XCTAssertEqual(annual.timeConvention, NativeCalculations.timeModel)
        XCTAssertEqual(monthlyOutput.months.first?.returnDate, annual.returnDate)
        let first = try XCTUnwrap(monthlyOutput.months.first)
        // Independent SwissReturns.json coordinates, listed in SolarEntryTests order.
        let lords = ["Jupiter", "Merkur", "Sunce", "Lagna", "Saturn", "Mars", "Venera", "Mjesec"]
        XCTAssertEqual(annual.patyamsa.periods.map(\.lord), lords)
        XCTAssertEqual(first.patyamsa.periods.map(\.lord), lords)
        let jupiter = try XCTUnwrap(first.patyamsa.periods.first)
        XCTAssertEqual(jupiter.end.timeIntervalSince(first.returnDate) / 86_400, 2.73497719, accuracy: 1e-6)
        XCTAssertEqual(first.patyamsa.periods.last?.end, monthlyOutput.months.dropFirst().first?.returnDate)
        XCTAssertEqual(monthlyOutput.months.last?.patyamsa.periods.last?.end, annual.nextReturnDate)
        let annualReport = try XCTUnwrap(annualOutput.annualTajika)
        let firstMonthReport = try XCTUnwrap(monthlyOutput.monthlyTajika[1])
        let secondMonthReport = try XCTUnwrap(monthlyOutput.monthlyTajika[2])
        XCTAssertEqual(annualReport, firstMonthReport,
                       "The first monthly chart is the annual chart and must use the same supported yoga/aspect rules")
        XCTAssertNotEqual(annualReport, secondMonthReport,
                          "Monthly reports must be calculated from their own chart, not copied from the annual report")
        XCTAssertEqual(monthlyOutput.monthlyTajika.count, monthlyOutput.months.count)
        XCTAssertFalse(annualReport.pairs.isEmpty)
        XCTAssertEqual(Set(annualReport.pairs.map(\.id)).count, annualReport.pairs.count)
        for pair in annualReport.pairs {
            XCTAssertEqual(pair.labels.contains("Ithasala"), pair.relation.ithasala)
            XCTAssertEqual(pair.labels.contains("Isarapha"), pair.relation.isarapha)
        }
        XCTAssertEqual(annualOutput.annualStrength.count, 7)
        XCTAssertEqual(annualOutput.annualStrength, monthlyOutput.monthlyStrength[1])
        XCTAssertNotEqual(monthlyOutput.monthlyStrength[1], monthlyOutput.monthlyStrength[2])
        XCTAssertEqual(monthlyOutput.monthlyStrength.count, 12)
        let mercury = try XCTUnwrap(annualOutput.annualStrength.first { $0.planet == "Merkur" })
        XCTAssertEqual(mercury.panchavargiya.total, 14.88, accuracy: 0.005)
        XCTAssertEqual(mercury.harsha.total, 10)
        for candidate in annual.varsheshwara.candidates {
            let row = try XCTUnwrap(annualOutput.annualStrength.first { $0.planet == candidate.planet })
            XCTAssertEqual(candidate.bala, row.panchavargiya,
                           "Lord election and displayed strength must use the same calculation")
        }
        let natalOutput = try NativeCalculations.calculate(CalculationRequest(
            person: person, kind: .natal, year: 2026, referenceDate: birth
        ))
        XCTAssertNil(natalOutput.shadbalaError)
        let natalHouses = try XCTUnwrap(natalOutput.bhavas[natalOutput.natal.julianDay]?.layout)
        XCTAssertEqual(natalHouses.houses[0].middle, natalOutput.natal.ascendantLongitude, accuracy: 1e-8)
        XCTAssertEqual(natalOutput.natalYogas, try NatalYoga.calculate(chart: natalOutput.natal))
        let yogaSummary = NatalYoga.summary(natalOutput.natalYogas)
        XCTAssertFalse(yogaSummary.isEmpty)
        XCTAssertEqual(Set(yogaSummary.map(\.familyID)).count, yogaSummary.count)
        XCTAssertTrue(yogaSummary.allSatisfy { (2...6).contains($0.meaning.split(separator: " ").count) })
        let sb = try XCTUnwrap(natalOutput.natalShadbala)
        XCTAssertEqual(sb.map(\.planet), PlanetaryStrength.planets)
        XCTAssertEqual(Set(sb.map(\.rank)), Set(1...7))
        XCTAssertTrue(sb.allSatisfy { $0.total.isFinite && $0.minimumRequired > 0 })
        for row in sb {
            XCTAssertEqual(row.rupas, row.total / 60, accuracy: 1e-10)
            XCTAssertEqual(row.requiredRatio, row.total / row.minimumRequired, accuracy: 1e-10)
        }
    }


    func testVimshottariUsesJulianYear() throws {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let person = Person(name: "Dasha reference", birthDate: birth,
                            latitude: 45.45, longitude: 16.0 + 22.0 / 60.0, timeZone: "Europe/Zagreb")
        let request = CalculationRequest(person: person, kind: .dasha, year: 2026, referenceDate: birth)
        let output = try NativeCalculations.calculate(request)
        XCTAssertEqual(output.vimshottariYear, .julian)
        let first = try XCTUnwrap(output.mahaDashas.first)
        let years = try XCTUnwrap(Dasha.lordYears[first.lord])
        let phase = try Dasha.lunarTimeFraction(chart: output.natal)
        XCTAssertEqual(birth.timeIntervalSince(first.start) / first.end.timeIntervalSince(first.start), phase, accuracy: 1e-10)
        XCTAssertNotEqual(phase, try Nakshatra.at(longitude: output.natal.positions["Mjesec"]!.longitude).fractionElapsed)
        XCTAssertEqual(first.end.timeIntervalSince(first.start) / 86400, years * 365.25, accuracy: 1e-8)
    }


    func testMonthlyLordAndProgressedMunthaReachBothAppTargets() throws {
        let birth = try XCTUnwrap(ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z"))
        let person = Person(name: "Monthly reference", birthDate: birth,
                            latitude: 45.45, longitude: 16 + 22.0 / 60, timeZone: "Europe/Zagreb")
        let request = CalculationRequest(person: person, kind: .masa, year: 2026, referenceDate: birth)
        let output = try NativeCalculations.calculate(request)
        let annual = try XCTUnwrap(output.annual)
        XCTAssertEqual(output.months.count, 12)
        for month in output.months {
            XCTAssertEqual(month.monthLord?.candidates.count, 5)
            XCTAssertEqual(month.monthLord?.candidates.first?.planet, Astro.signLords[annual.chart.ascendantSign])
            XCTAssertEqual(month.munthaLongitude, Astro.normalize(annual.munthaLongitude + 2.5 * Double(month.monthNumber - 1)))
        }
        XCTAssertEqual(output.months.first?.munthaLongitude, annual.munthaLongitude)
        XCTAssertTrue(output.months.allSatisfy { $0.munthaLongitude != nil && $0.monthLord != nil })
        XCTAssertNotEqual(output.months.first?.munthaLongitude, output.months[1].munthaLongitude)
    }

    func testMunthaDMSFormattingCarriesRoundedSecondsAcrossSigns() {
        XCTAssertEqual(AstroMath.positionDMS(46 + 30.0 / 60 + 57.0 / 3600), "Bik · 16°30′57″")
        XCTAssertEqual(AstroMath.positionDMS(359.999999), "Ovan · 00°00′00″")
        XCTAssertEqual(AstroMath.position(359.999999), "Ovan · 0.0000°")
        XCTAssertEqual(AstroMath.positionDMS(.nan), "—")
    }

}

final class SahamaNativeIntegrationTests: XCTestCase {
    private var person: Person {
        Person(name: "Marko", birthDate: ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z")!,
               latitude: 45.45, longitude: 16 + 22.0 / 60, timeZone: "Europe/Zagreb")
    }

    func testSahamasOnlyOnRequest() throws {
        var request = CalculationRequest(person: person, kind: .natal, year: 2026, referenceDate: person.birthDate)
        XCTAssertTrue(try NativeCalculations.calculate(request).sahamas.isEmpty)
        request.sahamaMonth = 1
        let rows = try NativeCalculations.calculate(request).sahamas
        XCTAssertEqual(rows.count, 75)
        XCTAssertTrue(rows.allSatisfy { $0.longitude != nil && !$0.sourceReferences.isEmpty })
    }

    func testMonthlySahamasUseOnlySelectedChart() throws {
        for index in 1...12 {
            let output = try NativeCalculations.calculate(.init(person: person, kind: .masa, year: 2026,
                referenceDate: person.birthDate, sahamaMonth: index))
            XCTAssertEqual(output.sahamas.count, 75)
            let chart = output.months[index - 1].chart
            let expected = SahamaCalculator.calculate(id: "Vivaha", context: .init(chart: chart, isDay: output.sahamaDay))
            XCTAssertEqual(output.sahamas.first { $0.id == "Vivaha" }, expected)
        }
    }
}

final class WorkspaceRestorationTests: XCTestCase {
    func testScreenIdentityIsIndependentOfPositionAndTitle() {
        XCTAssertEqual(Screen.allCases.map(\.id), [
            "natal", "dasha", "annual", "masa", "transit", "ashtakavarga", "sahamas", "jaimini"
        ])
        for screen in Screen.allCases {
            XCTAssertEqual(Screen.restore(screen.id), screen)
            XCTAssertEqual(Screen.restore(screen.rawValue), screen)
        }
        XCTAssertEqual(Screen.restore("Masa Praveša"), .masa)
        XCTAssertEqual(Screen.restore("Ashtakavarga"), .ashtakavarga)
        XCTAssertNil(CalculationKind(rawValue: "tithi"))
        XCTAssertNil(CalculationKind(rawValue: "hora"))
        XCTAssertEqual(Screen.jaimini.kind, .jaimini)
    }

    @MainActor
    func testOldExportAndRemovedRoutesRestoreTheSamePeopleAndMetadata() throws {
        let suite = "JyotishRestore." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = Person(name: "Prva", birthDate: Date(timeIntervalSince1970: 12345.25),
                           latitude: 46.01, longitude: 15.15, timeZone: "Europe/Zagreb", birthPlace: "Mjesto")
        let second = Person(name: "Druga", birthDate: Date(timeIntervalSince1970: 98765.75),
                            latitude: 47.15, longitude: -122.3, timeZone: "America/Los_Angeles", birthPlace: "Grad")
        let profiles = [first, second]
        let data = try JSONEncoder().encode(profiles)
        var rows = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        rows[1]["notes"] = ["tekst": "Bilješka o podacima rođenja"]
        rows[1]["favorite"] = true
        rows[1]["tithiPravesha"] = ["year": 2001]
        rows[1]["horaLord"] = "Merkur"
        rows[1]["planetary_hours"] = ["a", "b"]
        let original = try JSONSerialization.data(withJSONObject: rows)
        defaults.set(original, forKey: "people.v2")
        defaults.set("Vivaha|Putra", forKey: "sahama.favorites")
        defaults.set(second.id.uuidString, forKey: "selectedID")
        defaults.set("Hora", forKey: "lastScreen")
        let store = PersonStore(defaults: defaults)
        XCTAssertEqual(store.selectedScreen, .natal)
        XCTAssertEqual(store.selectedID, second.id)
        XCTAssertEqual(store.people, profiles)
        XCTAssertNil(store.storageError)
        let migrated = try XCTUnwrap(defaults.data(forKey: "people.v3"))
        for oldRoute: Any in ["Tithi", "tithi", "Hora", "hora", 7, "7", 8, "unknown"] {
            defaults.set(oldRoute, forKey: "selectedScreen")
            let restored = PersonStore(defaults: defaults)
            XCTAssertEqual(restored.selectedScreen, .natal)
            XCTAssertEqual(restored.selectedID, second.id)
            XCTAssertEqual(restored.people, profiles)
            XCTAssertEqual(defaults.data(forKey: "people.v3"), migrated)
        }
        store.selectedID = first.id
        store.selectedScreen = .jaimini
        XCTAssertEqual(defaults.string(forKey: "selectedScreen"), "jaimini")
        try store.save(second)
        let restarted = PersonStore(defaults: defaults)
        XCTAssertEqual(restarted.selectedID, first.id)
        XCTAssertEqual(restarted.selectedScreen, .jaimini)
        XCTAssertEqual(restarted.people, profiles)
        let exported = try restarted.exportValid()
        XCTAssertEqual(try JSONDecoder().decode([Person].self, from: exported), profiles)
        let clean = try XCTUnwrap(JSONSerialization.jsonObject(with: exported) as? [[String: Any]])
        XCTAssertEqual(clean[1]["notes"] as? [String: String], ["tekst": "Bilješka o podacima rođenja"])
        XCTAssertEqual(clean[1]["favorite"] as? Bool, true)
        XCTAssertNil(clean[1]["tithiPravesha"])
        XCTAssertNil(clean[1]["horaLord"])
        XCTAssertNil(clean[1]["planetary_hours"])
        XCTAssertEqual(defaults.string(forKey: "sahama.favorites"), "Vivaha|Putra")
        XCTAssertEqual(defaults.data(forKey: "people.v2"), original)
    }

    @MainActor
    func testUnreadableStoreCannotOverwriteProfilesOrSelection() throws {
        let suite = "JyotishUnreadable." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let invalid = Data("[{".utf8)
        let id = UUID()
        defaults.set(invalid, forKey: "people.v3")
        defaults.set(id.uuidString, forKey: "selectedPersonID")
        let store = PersonStore(defaults: defaults)
        XCTAssertNotNil(store.storageError)
        XCTAssertTrue(store.people.isEmpty)
        store.selectedID = nil
        XCTAssertThrowsError(try store.recover())
        XCTAssertThrowsError(try store.delete(id))
        XCTAssertThrowsError(try store.save(Person(name: "Test", birthDate: Date(timeIntervalSince1970: 12345),
            latitude: 45, longitude: 16, timeZone: "Europe/Zagreb")))
        XCTAssertEqual(defaults.data(forKey: "people.v3"), invalid)
        XCTAssertEqual(defaults.string(forKey: "selectedPersonID"), id.uuidString)
    }
}

final class ReviewPeriodModelTests: XCTestCase {
    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }

    private var person: Person {
        Person(name: "Shared review reference", birthDate: ISO8601DateFormatter().date(from: "1976-12-26T10:55:00Z")!,
               latitude: 45.45, longitude: 16 + 22.0 / 60, timeZone: "Europe/Zagreb")
    }

    func testJaiminiReusesNatalVimshottariAcrossReviewDates() throws {
        let subject = person
        let result = try NativeCalculations.calculate(.init(person: subject, kind: .jaimini,
            year: 1976, referenceDate: subject.birthDate))
        let snapshot = try XCTUnwrap(result.jaimini)
        XCTAssertEqual(snapshot.karakas.count, 7)
        for stamp in ["2001-02-01T10:00:00Z", "2026-03-10T12:00:00Z"] {
            let instant = try date(stamp)
            let periods = try XCTUnwrap(snapshot.periods(birthDate: subject.birthDate, at: instant))
            let dasha = try NativeCalculations.calculate(.init(person: subject, kind: .dasha,
                year: 1976, referenceDate: instant))
            XCTAssertNil(dasha.jaimini)
            for name in Astro.planetOrder {
                let expected = zip(Jaimini.Level.allCases, dasha.currentDashas).compactMap {
                    $1.lord == name ? $0 : nil
                }
                XCTAssertEqual(periods.levels(for: name), expected)
            }
        }
        XCTAssertNil(snapshot.periods(birthDate: subject.birthDate, at: subject.birthDate.addingTimeInterval(-1)))
        XCTAssertEqual(snapshot.karakas.count, 7)
    }

    func testJaiminiAtEndOfRangeRequiresNoSolarReturn() throws {
        var subject = person
        subject.birthDate = BirthMoment.supportedDates.upperBound
        let request = CalculationRequest(person: subject, kind: .jaimini, year: 2398,
                                         referenceDate: subject.birthDate)
        let result = try NativeCalculations.calculate(request)
        XCTAssertNotNil(result.jaimini)
        XCTAssertNil(result.annual)
        XCTAssertTrue(result.months.isEmpty)
        XCTAssertNil(result.natalShadbala)
        XCTAssertTrue(result.sahamas.isEmpty)
        let natal = try Ephemeris.chart(date: subject.birthDate, latitude: subject.latitude, longitude: subject.longitude)
        XCTAssertEqual(result.natal.positions, natal.positions)
        XCTAssertEqual(result.natal.ascendantLongitude, natal.ascendantLongitude)
    }

    @MainActor
    func testNonSolarReviewKeepsOnlyMatchingSelectionsAndDiscardsPendingSolarWork() async throws {
        let subject = person
        let instant = try date("2026-03-10T12:00:00Z")
        let model = ReviewPeriodModel(referenceDate: instant)
        await model.selectDate(instant, for: subject)
        let matching = try XCTUnwrap(model.selection)
        model.selectNonSolarDate(instant, for: subject)
        XCTAssertEqual(model.selection, matching)
        model.selectNonSolarDate(instant.addingTimeInterval(60), for: subject)
        XCTAssertNil(model.selection)
        XCTAssertEqual(model.referenceDate, instant.addingTimeInterval(60))
        let solar = Task { await model.selectDate(instant, for: subject) }
        for _ in 0..<100 {
            if model.isLoading || model.selection != nil || model.error != nil { break }
            await Task.yield()
        }
        var edited = subject
        edited.longitude += 0.1
        model.selectNonSolarDate(instant, for: edited)
        await solar.value
        XCTAssertFalse(model.isLoading)
        XCTAssertNil(model.error)
        XCTAssertNil(model.selection)
        XCTAssertEqual(model.referenceDate, instant)
        model.selectNonSolarDate(BirthMoment.supportedDates.lowerBound, for: edited)
        XCTAssertEqual(model.referenceDate, edited.birthDate)
        model.selectNonSolarDate(BirthMoment.supportedDates.upperBound, for: edited)
        XCTAssertEqual(model.referenceDate, BirthMoment.supportedDates.upperBound)
        XCTAssertNil(model.error)
    }

    @MainActor
    func testNewPersonSupersedesOlderChartForJaimini() async throws {
        let first = person
        var second = first
        second.id = UUID()
        second.birthDate.addTimeInterval(86400)
        let model = CalculationModel()
        let old = CalculationRequest(person: first, kind: .jaimini, year: 1976, referenceDate: first.birthDate)
        let latest = CalculationRequest(person: second, kind: .jaimini, year: 1976, referenceDate: second.birthDate)
        let oldTask = Task { await model.calculate(old) }
        for _ in 0..<100 {
            if model.isLoading || model.outputRequest != nil || model.error != nil { break }
            await Task.yield()
        }
        await model.calculate(latest)
        await oldTask.value
        XCTAssertNil(model.error)
        XCTAssertFalse(model.isLoading)
        XCTAssertEqual(model.outputRequest, latest)
        XCTAssertNotNil(model.output?.jaimini)
        XCTAssertEqual(model.output?.natal.julianDay, Ephemeris.julianDay(date: second.birthDate))
    }

    @MainActor
    func testCancelledCalculationCannotClearTheDisplayedChart() async throws {
        let subject = person
        let current = CalculationRequest(person: subject, kind: .ashtakavarga, year: 2026, referenceDate: subject.birthDate)
        let stale = CalculationRequest(person: subject, kind: .natal, year: 2026, referenceDate: subject.birthDate)
        let model = CalculationModel()
        await model.calculate(current)
        XCTAssertEqual(model.output?.ashtakavarga?.total, 337)
        // The task cannot enter the main actor until this test yields.
        let task = Task { @MainActor in await model.calculate(stale) }
        task.cancel()
        await task.value
        XCTAssertEqual(model.outputRequest, current)
        XCTAssertEqual(model.output?.ashtakavarga?.total, 337)
        XCTAssertFalse(model.isLoading)
        XCTAssertNil(model.error)
    }

    @MainActor
    func testSimulatorFixtureContainsAnnualAndMonthlyPairLabels() async throws {
        let instant = try date("2026-03-10T12:00:00Z")
        let birth = try XCTUnwrap(BirthMoment.candidates(wallClock: BirthMoment.defaultWallClock, zoneID: "Europe/Zagreb").first)
        let subject = Person(name: "UI", birthDate: birth, latitude: 45.44, longitude: 16.28, timeZone: "Europe/Zagreb")
        let period = ReviewPeriodModel(referenceDate: instant)
        await period.selectDate(instant, for: subject)
        let selection = try XCTUnwrap(period.selection)
        let report = try NativeCalculations.calculate(CalculationRequest(person: subject, kind: .masa,
            year: selection.year, referenceDate: instant))
        let annual = try XCTUnwrap(report.annualTajika)
        let monthly = try XCTUnwrap(report.monthlyTajika[selection.monthNumber])
        for chart in [annual, monthly] {
            XCTAssertTrue(chart.pairs.contains { !$0.labels.isEmpty })
        }
    }

    @MainActor
    func testDateMonthAndYearChangesCommitTheSameReviewInstant() async throws {
        let subject = person
        let instant = try date("2026-03-10T12:00:00Z")
        let model = ReviewPeriodModel(referenceDate: instant)
        XCTAssertFalse(model.isReady(for: subject))
        await model.selectDate(instant, for: subject)
        XCTAssertNil(model.error)
        XCTAssertTrue(model.isReady(for: subject))
        let initial = try XCTUnwrap(model.selection)
        XCTAssertEqual(model.referenceDate, instant, "A direct date edit must preserve the entered instant")
        XCTAssertEqual(initial.referenceDate, instant)
        XCTAssertEqual(initial.year, 2025, "March precedes this person's December solar return")
        XCTAssertEqual(initial.monthNumber, 3)

        await model.selectMonth(8, for: subject)
        let eighth = try XCTUnwrap(model.selection)
        XCTAssertEqual(eighth.year, 2025)
        XCTAssertEqual(eighth.monthNumber, 8)
        XCTAssertEqual(model.referenceDate, eighth.monthStarts[7])
        XCTAssertEqual(eighth.referenceDate, model.referenceDate)

        await model.selectYear(2027, for: subject)
        let later = try XCTUnwrap(model.selection)
        XCTAssertEqual(later.year, 2027)
        XCTAssertEqual(later.monthNumber, 8, "Changing the year preserves the globally selected solar month")
        XCTAssertEqual(model.referenceDate, later.monthStarts[7])
        XCTAssertEqual(later.referenceDate, model.referenceDate)
        XCTAssertGreaterThanOrEqual(model.referenceDate, later.annualStart)
        XCTAssertLessThan(model.referenceDate, later.annualEnd)

        await model.selectDate(later.annualEnd, for: subject)
        let next = try XCTUnwrap(model.selection)
        XCTAssertEqual(next.year, 2028)
        XCTAssertEqual(next.monthNumber, 1, "The exact annual boundary belongs to the new cycle")
        XCTAssertEqual(model.referenceDate, next.referenceDate)
    }

    @MainActor
    func testRequestedDatesClampToBirthAndTheSupportedUpperBound() async throws {
        let subject = person
        let model = ReviewPeriodModel(referenceDate: try date("2026-03-10T12:00:00Z"))
        await model.selectDate(BirthMoment.supportedDates.lowerBound.addingTimeInterval(-3600), for: subject)
        XCTAssertNil(model.error)
        XCTAssertTrue(model.isReady(for: subject))
        XCTAssertEqual(model.referenceDate, subject.birthDate)
        XCTAssertEqual(model.selection?.referenceDate, subject.birthDate)

        await model.selectDate(BirthMoment.supportedDates.upperBound.addingTimeInterval(3600), for: subject)
        XCTAssertEqual(model.referenceDate, BirthMoment.supportedDates.upperBound)
        // The next sidereal return for this late December birth falls beyond the files.
        XCTAssertNil(model.selection)
        XCTAssertNotNil(model.error)
        var earlier = subject
        earlier.birthDate = try date("1976-06-26T10:55:00Z")
        await model.selectDate(BirthMoment.supportedDates.upperBound, for: earlier)
        XCTAssertTrue(model.isReady(for: earlier))
        XCTAssertEqual(model.selection?.referenceDate, model.referenceDate)
    }

    @MainActor
    func testReadinessIncludesEditedDataOfTheSamePerson() async throws {
        let subject = person
        let model = ReviewPeriodModel(referenceDate: try date("2026-03-10T12:00:00Z"))
        await model.selectDate(model.referenceDate, for: subject)
        var edited = subject
        edited.longitude += 0.1
        XCTAssertEqual(edited.id, subject.id)
        XCTAssertTrue(model.isReady(for: subject))
        XCTAssertFalse(model.isReady(for: edited), "Old results cannot be reused after editing birth data")
        await model.selectDate(model.referenceDate, for: edited)
        XCTAssertNil(model.error)
        XCTAssertTrue(model.isReady(for: edited))
        XCTAssertFalse(model.isReady(for: subject))
    }

    @MainActor
    func testInvalidPeriodCannotExposeAPartiallyChangedDateAndCanRecover() async throws {
        let subject = person
        let instant = try date("2026-03-10T12:00:00Z")
        let model = ReviewPeriodModel(referenceDate: instant)
        await model.selectDate(instant, for: subject)
        let original = try XCTUnwrap(model.selection)
        await model.selectMonth(13, for: subject)
        XCTAssertNotNil(model.error)
        XCTAssertFalse(model.isReady(for: subject))
        XCTAssertFalse(model.isLoading)
        XCTAssertEqual(model.selection, original)
        XCTAssertEqual(model.referenceDate, instant)
        await model.selectDate(instant, for: subject)
        XCTAssertNil(model.error)
        XCTAssertTrue(model.isReady(for: subject))
    }

    @MainActor
    func testNewerPersonAndDateWinOverAnOverlappingResolution() async throws {
        let first = person
        var second = first
        second.id = UUID()
        second.name = "Newly selected person"
        second.longitude += 0.2
        let firstDate = try date("2025-03-10T12:00:00Z")
        let lastDate = try date("2027-07-10T14:00:00Z")
        let model = ReviewPeriodModel(referenceDate: firstDate)
        let older = Task { await model.selectDate(firstDate, for: first) }
        // Give the first action its turn without a wall-clock sleep. Its
        // detached work can still be running when the newer action arrives.
        for _ in 0..<100 {
            if model.isLoading || model.isReady(for: first) { break }
            await Task.yield()
        }
        await model.selectDate(lastDate, for: second)
        await older.value
        XCTAssertNil(model.error)
        XCTAssertFalse(model.isLoading)
        XCTAssertTrue(model.isReady(for: second))
        XCTAssertFalse(model.isReady(for: first))
        XCTAssertEqual(model.referenceDate, lastDate)
        XCTAssertEqual(model.selection?.referenceDate, lastDate)
    }
}
