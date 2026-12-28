import XCTest
@testable import JyotishCore

final class SourceFormulaTests: XCTestCase {
    func testWrappedArcIncludesBothEndpointsOnly() {
        let positions = ["Sunce": PlanetPosition(name:"Sunce", longitude:350, speed:1),
                         "Mjesec": PlanetPosition(name:"Mjesec", longitude:10, speed:13)]
        for asc in [(350.0).nextDown, 350, (350.0).nextUp, 0, (10.0).nextDown, 10, (10.0).nextUp] {
            let chart = Chart(julianDay:2451545, ascendantLongitude:asc, positions:positions)
            let context = SahamaChartContext(chart:chart, isDay:true, houseCusps:[])
            let row = SahamaCalculator.calculate(id:"Punya", context:context)
            XCTAssertNotNil(row.longitude)
            XCTAssertEqual(row.appliedCorrection, (10 < asc && asc < 350) ? 30 : 0)
            XCTAssertNil(SahamaCalculator.calculate(id:"Mrityu", context:context).longitude)
        }
    }

    // HR 4.2–3, pp. 373–387. Independent numerical transcription by passage.
    // The test computes longitudes without reading the calculator's expression tree.
    func testSeventyFiveOperandsAcrossAllAscendantsAndBothSects() throws {
        for sign in 0..<12 {
            for day in [true,false] {
                let asc = Double(sign * 30 + 2)
                let sun = 216.0, moon = 338.0, mars = 130.0, mercury = 61.0
                let jupiter = 154.0, venus = 192.0, saturn = 354.0
                let angles = [sun,moon,mars,mercury,jupiter,venus,saturn]
                let positions = Dictionary(uniqueKeysWithValues: zip(Shadbala.planets,angles).map {
                    ($0,PlanetPosition(name:$0, longitude:$1, speed:1))
                })
                let chart = Chart(julianDay:2451545,ascendantLongitude:asc,positions:positions)
                let cusps = (0..<12).map { (asc + Double(30 * $0 + $0 % 3)).truncatingRemainder(dividingBy:360) }
                let context = SahamaChartContext(chart:chart,isDay:day,houseCusps:cusps)
                func lord(_ house: Int) -> Double { positions[Astro.signLords[(sign + house - 1) % 12]]!.longitude }
                func arc(_ a: Double,_ b: Double,_ origin: Double? = nil) -> Double {
                    let c = origin ?? asc
                    let inside = a < b ? c >= b || c <= a : b <= c && c <= a
                    return (a - b + c + (inside ? 360 : 390)).truncatingRemainder(dividingBy:360)
                }
                func swap(_ a: Double,_ b: Double,_ c: Double? = nil) -> Double {
                    day ? arc(a,b,c) : arc(b,a,c)
                }
                let fortune = swap(moon,sun), teacher = swap(sun,moon), fame = swap(jupiter,fortune)
                let expected: [String:Double] = [
                    "Punya":fortune,"Guru":teacher,"Vidya":teacher,"Yashas":fame,
                    "Mitra":swap(teacher,fortune,venus),"Mahatmya":swap(fortune,mars),"Asha":swap(saturn,venus),
                    "Samarthata":lord(1) == mars ? arc(jupiter,mars) : swap(mars,lord(1)),
                    "Bhratri":arc(jupiter,saturn),"Gaurava":day ? arc(jupiter,moon,sun) : arc(jupiter,sun,moon),
                    "Rajya":swap(saturn,sun),"Pitri":swap(saturn,sun),"Matri":swap(moon,venus),
                    "Suta":arc(jupiter,moon),"Jivita":swap(saturn,jupiter),"Jala":swap(moon,venus),
                    "Karma":swap(mars,mercury),"Roga":arc(asc,moon),
                    "Manmatha":lord(1) == moon ? arc(sun,moon) : swap(moon,lord(1)),
                    "Kali":swap(jupiter,mars),"Kshama":swap(jupiter,mars),"Shastra":swap(jupiter,saturn,mercury),
                    "Bandhu":arc(mercury,moon),"Bandaka":swap(moon,mercury),"Mrityu":arc(cusps[7],moon,saturn),
                    "Paradesa":arc(cusps[8],lord(9)),"Artha":arc(cusps[1],lord(2)),"Anyadara":arc(venus,sun),
                    "Anyakarma":swap(moon,saturn),"Vanij":arc(moon,mercury),
                    "Karyasiddhi":day ? arc(saturn,sun,mars) : arc(saturn,moon,jupiter),
                    "Vivaha":arc(venus,saturn),"Prasuti":swap(jupiter,mercury),"Santapa":arc(saturn,moon,cusps[5]),
                    "Shraddha":arc(venus,mars),"Preeti":arc(teacher,fortune),"Bala":fame,"Deha":fame,
                    "Jadya":swap(mars,saturn,mercury),"Vyapara":arc(mars,mercury),"Paniyapatana":swap(saturn,moon),
                    "Ripu":swap(mars,saturn),"Shaurya":swap(fortune,mars),"Upaya":swap(sun,jupiter),
                    "Daridra":swap(fortune,mercury,mercury),"Guruta":day ? arc(10,sun) : arc(33,moon),
                    "Jalapatha":swap(105,saturn),"Bandhana":swap(fortune,saturn),"Duhitri":arc(venus,moon),
                    "Ashva":swap(fortune,sun,cusps[10]),"Bharya":arc(lord(7) == venus ? jupiter : lord(7),venus,cusps[6]),
                    "Bandhamoksha":arc(saturn,fortune,saturn),"Duhkha":arc(fortune,jupiter,mars),
                    "Anga":swap(mars,saturn),"Klesha":swap(moon,mars,sun),"Gamagama":swap(sun,saturn),
                    "Gaja":arc(moon,jupiter),"Sanmati":swap(jupiter,sun),"Ghata":arc(jupiter,fortune),
                    "Ushtra":arc(270,mars),"Chatushpada":swap(cusps[11],swap(mars,saturn)),
                    "Vyasana":arc(asc,saturn),"Krishi":arc(mars,saturn),"Drishti":swap(moon,sun),
                    "Pitrivya":swap(sun,saturn),"Akhetaka":swap(cusps[5],lord(6),cusps[11]),
                    "Bhritya":swap(moon,mercury),"Buddhi":swap(jupiter,sun),"Prapti":arc(cusps[10],lord(11)),
                    "Nidhi":arc(asc,lord(4)),"Dhairya":swap(fortune,mars),"Jnati":teacher,"Rina":arc(saturn,venus),
                    "Garbha":arc(lord(5),asc,cusps[4]),"Satya":arc(moon,mercury)
                ]
                XCTAssertEqual(expected.count,75)
                let rows = SahamaCalculator.calculate(context:context)
                XCTAssertEqual(Set(rows.map(\.id)),Set(expected.keys))
                for row in rows {
                    XCTAssertEqual(row.longitude,expected[row.id],row.id)
                    XCTAssertFalse(row.sourceReferences.isEmpty)
                    XCTAssertEqual(row.verification == .documentedVariant,["Ushtra","Gamagama"].contains(row.id))
                }
            }
        }
    }

    func testDirectedAspectWeightsAndFallbackEvidence() throws {
        XCTAssertEqual(Varsheshwara.aspectWeight(from:0,to:2),2.0/3)
        XCTAssertEqual(Varsheshwara.aspectWeight(from:2,to:0),1.0/6)
        XCTAssertEqual(Varsheshwara.aspectWeight(from:9,to:0),0.25)
        let points = Dictionary(uniqueKeysWithValues:Tajika.planets.map { ($0, PlanetPosition(name:$0,longitude:35,speed:1)) })
        let chart = Chart(julianDay:2451545,ascendantLongitude:5,positions:points)
        let one = try Varsheshwara.calculate(natalAscendantSign:0,munthaSign:0,chart:chart,isDaytime:true,natalChart:chart)
        XCTAssertEqual(one.winner?.planet,"Mars")
        let several = try Varsheshwara.calculate(natalAscendantSign:0,munthaSign:1,chart:chart,isDaytime:true,natalChart:chart)
        XCTAssertNil(several.winner)
        XCTAssertTrue(several.reason.contains("2.6"))
    }
}
