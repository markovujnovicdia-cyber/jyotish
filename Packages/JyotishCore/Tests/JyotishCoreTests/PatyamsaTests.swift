import Foundation
import XCTest
import JyotishCore

final class PatyamsaTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    private let day = 86_400.0
    private let order = ["Merkur", "Venera", "Mars", "Sunce", "Lagna", "Jupiter", "Saturn", "Mjesec"]

    // Reverse the signs so absolute longitude would give the wrong order.
    private func chart(_ degrees: [Double], names: [String]? = nil) -> Chart {
        var ascendant = Double.nan
        var positions: [String: PlanetPosition] = [:]
        for (index, pair) in zip(names ?? order, degrees).enumerated() {
            let (name, degree) = pair
            let longitude = Double(8 - index) * 30 + degree
            if name == "Lagna" { ascendant = longitude }
            else { positions[name] = PlanetPosition(name: name, longitude: longitude, speed: 1) }
        }
        return Chart(julianDay: 2451910.5, ascendantLongitude: ascendant, positions: positions)
    }

    private func assertCoverage(_ rows: [DashaPeriod], from start: Date, to end: Date) {
        XCTAssertEqual(rows.first?.start, start)
        XCTAssertEqual(rows.last?.end, end)
        for row in rows {
            XCTAssertGreaterThan(row.end, row.start)
            XCTAssertTrue(row.contains(row.start))
            XCTAssertFalse(row.contains(row.end))
        }
        XCTAssertEqual(rows.dropFirst().map(\.start), rows.dropLast().map(\.end))
    }

    func testThirtyDaysUseDifferencesWithinSigns() throws {
        let input = chart([3, 5, 8, 10, 12, 16, 21, 25])
        let end = start.addingTimeInterval(30 * day)
        let schedule = try PatyamsaDasha(chart: input, start: start, end: end)
        assertCoverage(schedule.periods, from: start, to: end)
        XCTAssertEqual(schedule.periods.map(\.lord), order)
        for (row, days) in zip(schedule.periods, [3.6, 2.4, 3.6, 2.4, 2.4, 4.8, 6, 4.8]) {
            XCTAssertEqual(row.end.timeIntervalSince(row.start) / day, days, accuracy: 1e-10)
        }
    }

    func testHayanaratnaExampleAndRotatedSubperiods() throws {
        // §7.1, longitudes in arcseconds. §7.8, Gansten's correction in note 2.
        let names = ["Merkur", "Lagna", "Sunce", "Venera", "Jupiter", "Mars", "Saturn", "Mjesec"]
        let seconds = [8304, 31982, 34619, 59786, 69817, 71828, 79023, 101791]
        let input = chart(seconds.map { Double($0) / 3600 }, names: names)
        let schedule = try PatyamsaDasha(chart: input, start: start, end: start.addingTimeInterval(360 * day))
        XCTAssertEqual(schedule.periods.map(\.lord), names)
        let venus = try XCTUnwrap(schedule.periods.first { $0.lord == "Venera" })
        XCTAssertEqual(venus.end.timeIntervalSince(venus.start) / day, 89.00708314, accuracy: 1e-8)
        let children = try schedule.subperiods(of: venus)
        assertCoverage(children, from: venus.start, to: venus.end)
        XCTAssertEqual(children.map(\.lord), Array(names.dropFirst(3)) + Array(names.prefix(3)))
        let first = try XCTUnwrap(children.first)
        XCTAssertEqual(first.end.timeIntervalSince(first.start) / day, 22.00628014, accuracy: 1e-8)
        let foreign = DashaPeriod(lord: venus.lord, start: start, end: venus.end)
        XCTAssertThrowsError(try schedule.subperiods(of: foreign))
    }

    func testTiesUsePreviousStrictlyLowerDegreeAndZeroHasNoDuration() throws {
        let input = chart([0, 3, 7, 7, 10, 12, 14, 16])
        let end = start.addingTimeInterval(20 * day)
        let rows = try PatyamsaDasha(chart: input, start: start, end: end).periods
        assertCoverage(rows, from: start, to: end)
        XCTAssertEqual(rows.count, 7)
        XCTAssertEqual(Set(rows.map(\.lord)), Set(order.dropFirst()))
        for row in rows where row.lord == "Mars" || row.lord == "Sunce" {
            XCTAssertEqual(row.end.timeIntervalSince(row.start) / day, 4, accuracy: 1e-10)
        }
    }

    func testInvalidChartOrIntervalThrows() {
        let input = chart([3, 5, 8, 10, 12, 16, 21, 25])
        let end = start.addingTimeInterval(day)
        XCTAssertThrowsError(try PatyamsaDasha(chart: chart(Array(repeating: 0, count: 8)), start: start, end: end))
        XCTAssertThrowsError(try PatyamsaDasha(chart: input, start: end, end: start))
        XCTAssertThrowsError(try PatyamsaDasha(chart: input, start: start, end: start))
        XCTAssertThrowsError(try PatyamsaDasha(chart: chart([3, 5, 8, 10, 12, 16, 21]), start: start, end: end))
        XCTAssertThrowsError(try PatyamsaDasha(chart: chart([3, 5, 8, 10, .nan, 16, 21, 25]), start: start, end: end))
    }

    func testEachMonthUsesItsOwnChartAndExactSolarBoundaries() throws {
        let birth = Date(timeIntervalSince1970: 946728000)
        let annual = try Annual.calculate(birthDate: birth, latitude: 45.81, longitude: 15.98, year: 2025)
        let sun = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: birth))
        let months = try Annual.masa(natalSunLongitude: sun, annualJulianDay: annual.chart.julianDay,
                                     latitude: annual.latitude, longitude: annual.longitude, annualContext: annual)
        let year = annual.patyamsa.periods
        assertCoverage(year, from: annual.returnDate, to: annual.nextReturnDate)
        XCTAssertEqual(months.count, 12)
        let first = try XCTUnwrap(months.first)
        XCTAssertEqual(first.returnDate, annual.returnDate)
        XCTAssertEqual(first.patyamsa.periods.map(\.lord), year.map(\.lord))
        for (m, y) in zip(first.patyamsa.periods, year) {
            let monthShare = m.end.timeIntervalSince(m.start) / first.nextReturnDate.timeIntervalSince(first.returnDate)
            let yearShare = y.end.timeIntervalSince(y.start) / annual.nextReturnDate.timeIntervalSince(annual.returnDate)
            XCTAssertEqual(monthShare, yearShare, accuracy: 1e-10)
        }
        for (i, month) in months.enumerated() {
            let end = i + 1 < months.count ? months[i + 1].returnDate : annual.nextReturnDate
            XCTAssertEqual(month.nextReturnDate, end)
            let rows = month.patyamsa.periods
            assertCoverage(rows, from: month.returnDate, to: end)
            XCTAssertEqual(Set(rows.map(\.lord)), Set(order))
            // With distinct nonzero degrees, the cumulative share through a
            // lord equals its own degree divided by the largest degree.
            var degrees = month.chart.positions.mapValues { $0.degree }
            degrees["Lagna"] = month.chart.ascendantLongitude.truncatingRemainder(dividingBy: 30)
            let maximum = try XCTUnwrap(order.compactMap { degrees[$0] }.max())
            for row in rows {
                let fraction = row.end.timeIntervalSince(month.returnDate) / end.timeIntervalSince(month.returnDate)
                XCTAssertEqual(fraction, try XCTUnwrap(degrees[row.lord]) / maximum, accuracy: 1e-10)
            }
            for row in rows {
                let children = try month.patyamsa.subperiods(of: row)
                assertCoverage(children, from: row.start, to: row.end)
                XCTAssertEqual(children.first?.lord, row.lord)
            }
        }
    }
}
