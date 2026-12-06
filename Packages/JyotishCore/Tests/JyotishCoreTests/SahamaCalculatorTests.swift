import XCTest
@testable import JyotishCore

final class SahamaCalculatorTests: XCTestCase {
    private func context(asc: Double = 250, sun: Double = 128 + 10.0/60,
                         moon: Double = 192 + 10.0/60, day: Bool = true,
                         overrides: [String:Double] = [:]) -> SahamaChartContext {
        var raw: [String:Double] = ["Sunce":sun,"Mjesec":moon,"Mars":100,"Merkur":220,
                                   "Jupiter":200,"Venera":150,"Saturn":310]
        for (name,value) in overrides { raw[name]=value }
        let positions=raw.mapValues { PlanetPosition(name:"",longitude:$0,speed:1) }
        let named=Dictionary(uniqueKeysWithValues:positions.map { name,point in
            (name,PlanetPosition(name:name,longitude:point.longitude,speed:point.speed)) })
        let chart=Chart(julianDay:2451545,ascendantLongitude:asc,positions:named)
        return SahamaChartContext(chart:chart,isDay:day,latitude:45.45,longitude:16.366666667,
            houseCusps:(0..<12).map { Astro.normalize(asc+Double($0*30)) })
    }

    func testSeventyFiveAttestedIdentitiesAndTwoWordCroatianNames() {
        XCTAssertEqual(SahamaCatalog.classical.count,75)
        XCTAssertEqual(Set(SahamaCatalog.classical.map(\.id)).count,75)
        for definition in SahamaCatalog.definitions {
            XCTAssertEqual(definition.croatianMeaning.split(whereSeparator: { $0.isWhitespace }).count,2,definition.id)
            XCTAssertEqual(definition.displayName,"\(definition.sanskritName) – \(definition.croatianMeaning)")
            XCTAssertFalse(definition.sourceReferences.isEmpty,definition.id)
        }
        XCTAssertEqual(SahamaCatalog.definition(id:"Putra")?.id,"Suta")
        XCTAssertEqual(SahamaCatalog.definition(id:"Sastra")?.id,"Shastra")
        XCTAssertEqual(SahamaCatalog.definition(id:"Sraddha")?.id,"Shraddha")
        XCTAssertEqual(SahamaCatalog.definition(id:"Bala")?.croatianMeaning,"Vojna snaga")
        XCTAssertEqual(SahamaCatalog.definition(id:"Jala")?.croatianMeaning,"Tjelesni sjaj")
        XCTAssertEqual(SahamaCatalog.definition(id:"Shastra")?.croatianMeaning,"Sveto učenje")
        // Distinct traditional meanings sharing a formula remain distinct.
        XCTAssertNotEqual(SahamaCatalog.definition(id:"Kali")?.id,SahamaCatalog.definition(id:"Kshama")?.id)
    }

    func testPublishedPunyaDayAndNightExamplesHayanaratnaPages358To359() throws {
        // Source uses zero-based zodiac sign counts: Sun4,8,10; Moon6,12,10.
        // Day asc8,10 yields11,14; night asc2,14 yields0,10.
        let day=SahamaCalculator.calculate(id:"Punya",context:context())
        XCTAssertEqual(try XCTUnwrap(day.longitude),344,accuracy:1e-10)
        XCTAssertEqual(day.appliedCorrection,30)
        let night=SahamaCalculator.calculate(id:"Punya",context:context(asc:74,day:false))
        XCTAssertEqual(try XCTUnwrap(night.longitude),10,accuracy:1e-10)
        XCTAssertEqual(night.appliedCorrection,0)
    }

    func testAllSeventyFiveHaveFiniteDeterministicResultsAcrossDayNightAndZodiacWrap() throws {
        for asc in [0.0,29.999999,90,179.5,359.999999] {
            for day in [true,false] {
                let c=context(asc:asc,day:day)
                let first=SahamaCalculator.calculate(context:c)
                XCTAssertEqual(first.count,75)
                XCTAssertEqual(first,SahamaCalculator.calculate(context:c))
                for row in first {
                    XCTAssertNil(row.error,row.id)
                    let longitude=try XCTUnwrap(row.longitude,row.id)
                    XCTAssertTrue(longitude.isFinite && longitude>=0 && longitude<360,row.id)
                    XCTAssertFalse(row.sourceReferences.isEmpty,row.id)
                }
            }
        }
        let camel=SahamaCalculator.calculate(id:"Ushtra",context:context())
        XCTAssertNotNil(camel.longitude)
        XCTAssertEqual(camel.verification,.documentedVariant)
        XCTAssertTrue(camel.formula?.note?.contains("270°") == true)
        XCTAssertEqual(SahamaCalculator.formulas(for:"Ushtra").count,1)
    }

    func testTraditionalAliasesAndDependenciesDoNotCollapseDistinctIdentities() throws {
        for day in [true,false] {
            let c=context(day:day)
            let result=Dictionary(uniqueKeysWithValues:SahamaCalculator.calculate(context:c).map { ($0.id,$0) })
            XCTAssertEqual(result["Guru"]?.longitude,result["Vidya"]?.longitude)
            XCTAssertEqual(result["Jala"]?.longitude,result["Matri"]?.longitude)
            XCTAssertEqual(result["Bala"]?.longitude,result["Yashas"]?.longitude)
            XCTAssertEqual(result["Deha"]?.longitude,result["Yashas"]?.longitude)
            XCTAssertEqual(result["Kali"]?.longitude,result["Kshama"]?.longitude)
            XCTAssertEqual(result["Dhairya"]?.longitude,result["Mahatmya"]?.longitude)
            XCTAssertEqual(result["Jnati"]?.longitude,result["Vidya"]?.longitude)
            XCTAssertEqual(result["Preeti"]?.dependencies,["Vidya","Punya"])
            XCTAssertEqual(SahamaCalculator.calculate(id:"Putra",context:c).longitude,result["Suta"]?.longitude)
            if day { XCTAssertEqual(result["Daridra"]?.longitude,result["Punya"]?.longitude) }
        }
    }

    func testSpecialRulersUseNamedExceptionsInsteadOfUniversalNightReversal() throws {
        let abilityDay=SahamaCalculator.calculate(id:"Samarthata",context:context(asc:5,day:true))
        let abilityNight=SahamaCalculator.calculate(id:"Samarthata",context:context(asc:5,day:false))
        XCTAssertEqual(try XCTUnwrap(abilityDay.longitude),135,accuracy:1e-10)
        XCTAssertEqual(abilityDay.longitude,abilityNight.longitude)
        let moonDay=SahamaCalculator.calculate(id:"Manmatha",context:context(asc:95,day:true))
        let moonNight=SahamaCalculator.calculate(id:"Manmatha",context:context(asc:95,day:false))
        XCTAssertEqual(moonDay.longitude,moonNight.longitude)
        // AscAries => seventhLibra => Venus. Wife then uses Moon's dispositor.
        let wife=SahamaCalculator.calculate(id:"Bharya",context:context(asc:10,moon:100))
        XCTAssertEqual(try XCTUnwrap(wife.longitude),140,accuracy:1e-10)
    }

    func testPitrivyaUsesSanskritOperandsRatherThanReversedEnglishTranslation() throws {
        // TM30: sūrye mandaviśuddhe = Sun minus Saturn. With Asc250,
        // Sun128°10′, Saturn310°. Asc250° is outside the Saturn→Sun
        // directed arc by day, so the additional sign is required.
        let day=SahamaCalculator.calculate(id:"Pitrivya",context:context())
        XCTAssertEqual(try XCTUnwrap(day.longitude),98+10.0/60,accuracy:1e-10)
        let night=SahamaCalculator.calculate(id:"Pitrivya",context:context(day:false))
        XCTAssertEqual(try XCTUnwrap(night.longitude),71+50.0/60,accuracy:1e-10)
    }

    func testMissingInputIsUnavailableInsteadOfNumericZeroOrWeakness() {
        let c=context()
        let missing=Chart(julianDay:c.chart.julianDay,ascendantLongitude:c.chart.ascendantLongitude,
            positions:c.chart.positions.filter { $0.key != "Mjesec" })
        let result=SahamaCalculator.calculate(id:"Punya",context:SahamaChartContext(chart:missing,isDay:true))
        XCTAssertNil(result.longitude)
        XCTAssertNotNil(result.error)
        XCTAssertFalse(result.permitsStrictAssessment)
        let noCusps=SahamaCalculator.calculate(id:"Artha",context:SahamaChartContext(chart:c.chart,isDay:true))
        XCTAssertNil(noCusps.longitude)
        XCTAssertNotNil(noCusps.error)
    }

    func testCatalogueAndFormulasContainOnlyTheSeventyFiveClassicalSahamas() {
        let expected = Set(SahamaCatalog.classical.map(\.id))
        XCTAssertEqual(expected.count, 75)
        XCTAssertEqual(Set(SahamaCatalog.definitions.map(\.id)), expected)
        XCTAssertEqual(Set(SahamaCatalog.all.map(\.id)), expected)
        XCTAssertEqual(Set(SahamaCalculator.canonicalFormulas.keys), expected)
        XCTAssertTrue(SahamaCatalog.definitions.allSatisfy { $0.category == .classical })
        for removed in ["Labha", "derived.house9.Punya", "derived.house4.Matri",
                        "derived.house3.Bhratri", "derived.house7.Bharya"] {
            XCTAssertNil(SahamaCatalog.definition(id: removed), removed)
            XCTAssertTrue(SahamaCalculator.formulas(for: removed).isEmpty, removed)
            let calculation = SahamaCalculator.calculate(id: removed, context: context())
            XCTAssertNil(calculation.longitude, removed)
            XCTAssertNotNil(calculation.error, removed)
        }
        XCTAssertEqual(SahamaCalculator.calculate(context: context()).count, 75)
    }

    func testCompatibilityBoundaryPreservesEveryExistingValueWithoutFillingUnknowns() throws {
        let c=context()
        let old=try Sahams.calculate(ascendant:c.chart.ascendantLongitude,positions:c.chart.positions,isDay:true,
            convention:.parasharaLight,houseCusps:c.houseCusps)
        let names=["Punya":"Punya","Vidya":"Vidya","Yashas":"Yasha","Mitra":"Mitra","Vivaha":"Vivaha",
                   "Preeti":"Preeti","Suta":"Putra","Karma":"Karma","Vyapara":"Vyapara","Artha":"Artha",
                   "Roga":"Roga","Matri":"Matri","Pitri":"Pitri","Bandhu":"Bandhu","Bhratri":"Bhratri",
                   "Rajya":"Rajya","Shastra":"Sastra","Shraddha":"Sraddha","Paradesa":"Paradesa","Prapti":"Labha"]
        for (canonical,legacy) in names {
            let result=SahamaCalculator.calculate(id:canonical,context:c,method:.compatibility)
            XCTAssertEqual(result.longitude,old[legacy],canonical)
        }
        XCTAssertNil(SahamaCalculator.calculate(id:"Guru",context:c,method:.compatibility).longitude)
    }
}
