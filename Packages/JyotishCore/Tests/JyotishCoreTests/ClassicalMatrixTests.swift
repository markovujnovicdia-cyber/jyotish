import Foundation
import XCTest
@testable import JyotishCore

final class ClassicalMatrixTests: XCTestCase {
    // Hāyanaratna 2.5. Durations as printed, independently of cumulative bounds.
    func testEveryHaddaDegreeAndBothSidesOfEveryBoundary() throws {
        let terms = ["J6 V6 B8 M5 S5","V8 B6 J8 S5 M3","B6 V6 J5 M7 S6","M7 V6 B6 J7 S4",
                     "J6 V5 S7 B6 M6","B7 V10 J4 M7 S2","S6 B8 J7 V7 M2","M7 V4 B8 J5 S6",
                     "J12 V5 B4 M5 S4","B7 J7 V8 S4 M4","B7 V6 J7 M5 S5","V12 J4 B3 M9 S2"]
        let names = ["B":"Merkur","J":"Jupiter","V":"Venera","S":"Saturn","M":"Mars"]
        for (sign, line) in terms.enumerated() {
            var degree = 0
            for term in line.split(separator: " ") {
                let name = try XCTUnwrap(names[String(term.prefix(1))])
                for _ in 0..<(try XCTUnwrap(Int(term.dropFirst()))) {
                    for d in [Double(degree), Double(degree).nextUp, Double(degree + 1).nextDown] {
                        XCTAssertEqual(PlanetaryStrength.huddaLord(sign: sign, degree: d), name)
                    }
                    degree += 1
                }
            }
            XCTAssertEqual(degree, 30)
        }
    }

    private struct Sample: Decodable {
        let ascendantLongitude: Double
        let positions: [String:Double]?
        let planets: [Point]?
        struct Point: Decodable { let name: String, longitude: Double, speed: Double }
        var chart: Chart {
            var values = (positions ?? [:]).mapValues { $0 }
            for p in planets ?? [] { values[p.name] = p.longitude }
            let points = values.map { name, value in
                (name, PlanetPosition(name: name, longitude: value, speed: planets?.first { $0.name == name }?.speed ?? 0))
            }
            return Chart(julianDay: 2451545, ascendantLongitude: ascendantLongitude, positions: Dictionary(uniqueKeysWithValues: points))
        }
    }

    private func charts(_ resource: String) throws -> [Chart] {
        struct Corpus: Decodable { let cases: [Sample] }
        let url = try XCTUnwrap(Bundle.module.url(forResource: resource, withExtension: "json"))
        return try JSONDecoder().decode(Corpus.self, from: Data(contentsOf: url)).cases.map(\.chart)
    }

    func testAllPublishedInputsWithoutImportingReportedLabels() throws {
        let samples = try charts("PL9TajikaPublished")
        XCTAssertEqual(samples.count, 12)
        for chart in samples {
            let context = SahamaChartContext(chart: chart, isDay: true)
            let pairs = try Tajika.relations(positions: chart.positions)
            XCTAssertEqual(Set(pairs.map(\.id)).count, 21)
            for name in Tajika.planets {
                let checks = SahamaYogaEngine.evaluate(context: context, sahamaLord: name)
                XCTAssertEqual(Set(checks.map(\.name)).count, 16)
                for check in checks {
                    if check.verification == .unverified { XCTAssertNil(check.found) }
                    guard let b = check.counterpart else { continue }
                    let r = try Tajika.relation(chart.positions[name]!, chart.positions[b]!)
                    XCTAssertTrue(Set(check.helpers).isDisjoint(with: [name,b]))
                    switch check.name {
                    case "Ithasala": XCTAssertEqual(check.found, r.ithasala)
                    case "Isarapha": XCTAssertEqual(check.found, r.isarapha)
                    case "Manau":
                        XCTAssertEqual(check.found, !check.helpers.isEmpty)
                        XCTAssertTrue(Set(check.helpers).isSubset(of: ["Mars","Saturn"]))
                    case "Radda":
                        if check.found == true { XCTAssertTrue(r.ithasala); XCTAssertNotNil(check.note) }
                    case "Kambula":
                        if check.found == true { XCTAssertEqual(check.helpers, ["Mjesec"]); XCTAssertTrue(r.ithasala) }
                    default: break
                    }
                }
            }
        }
    }

    func testAllSahamasInBothSectsAndAcrossDirectedArc() throws {
        let samples = try charts("PL9SahamsDayNight") + charts("PL9TajikaPublished")
        XCTAssertEqual(samples.count, 15)
        for chart in samples {
            let cusps = (0..<12).map { Astro.normalize(chart.ascendantLongitude + Double($0 * 30)) }
            for day in [true,false] {
                let context = SahamaChartContext(chart: chart, isDay: day, houseCusps: cusps)
                let rows = SahamaCalculator.calculate(context: context)
                XCTAssertEqual(Set(rows.map { $0.definition.id }).count, 75)
                for row in rows {
                    let id = row.definition.id
                    XCTAssertEqual(row, SahamaCalculator.calculate(id: id, context: context))
                    guard let value = row.longitude else { XCTAssertNotNil(row.error); continue }
                    XCTAssertTrue((0..<360).contains(value))
                    if row.inputs.count == 1 { XCTAssertEqual(value, row.inputs[0]); continue }
                    guard row.inputs.count == 3 else { XCTFail(id); continue }
                    let a = row.inputs[0], b = row.inputs[1], c = row.inputs[2]
                    let inside = b <= a ? (b...a).contains(c) : (c >= b || c <= a)
                    XCTAssertEqual(row.appliedCorrection, inside ? 0 : 30, id)
                    XCTAssertEqual(value, Astro.normalize(c + a - b + (inside ? 0 : 30)), accuracy: 1e-9, id)
                }
                func result(_ id: String) throws -> Double { try XCTUnwrap(rows.first { $0.definition.id == id }?.longitude) }
                let mitra = try XCTUnwrap(rows.first { $0.definition.id == "Mitra" })
                let guru = try result("Guru"), punya = try result("Punya")
                XCTAssertEqual(mitra.inputs, [day ? guru : punya, day ? punya : guru, chart.positions["Venera"]!.longitude])
                XCTAssertEqual(try result("Guru"), try result("Vidya"))
                XCTAssertEqual(try result("Rajya"), try result("Pitri"))
            }
        }
    }

    func testFiveRolesAcrossAllSignsDayAndNight() throws {
        let sample = try XCTUnwrap(charts("PL9TajikaPublished").first)
        for sign in 0..<12 {
            let chart = Chart(julianDay: 2451545, ascendantLongitude: Double(sign * 30), positions: sample.positions)
            for day in [true,false] {
                for annual in 0..<12 {
                    let result = try MasaLord.calculate(annualAscendantSign: annual, munthaSign: 4, chart: chart, isDaytime: day)
                    XCTAssertEqual(result.candidates.count, 5)
                    XCTAssertEqual(result.candidates[0].planet, Astro.signLords[annual])
                    XCTAssertEqual(result.candidates[1].planet, "Sunce")
                    XCTAssertEqual(result.candidates[2].planet, Astro.signLords[sign])
                    XCTAssertEqual(result.candidates[3].planet, Astro.signLords[chart.positions[day ? "Sunce" : "Mjesec"]!.signIndex])
                    for c in result.candidates {
                        let distance = (chart.positions[c.planet]!.signIndex - sign + 12) % 12
                        XCTAssertEqual(c.aspectsAscendant, ![1,5,7,11].contains(distance))
                    }
                }
            }
        }
        XCTAssertThrowsError(try MasaLord.calculate(annualAscendantSign: 12, munthaSign: 4, chart: sample, isDaytime: true))
        XCTAssertThrowsError(try MasaLord.calculate(annualAscendantSign: 0, munthaSign: -1, chart: sample, isDaytime: true))
    }
}
