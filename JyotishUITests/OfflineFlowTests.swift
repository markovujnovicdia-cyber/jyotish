import XCTest

final class OfflineFlowTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func freshApp() -> XCUIApplication {
        let app = XCUIApplication()
        // The app uses a dedicated test defaults suite, preserving real saved people.
        app.launchArguments = ["-ui-testing-reset"]
        app.launch()
        return app
    }

    func testCreatePersonAndCalculateWithoutServer() throws {
        let app = freshApp()
        let add = app.buttons["add-person"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let name = app.textFields["person-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Simulator reference")
        // The form supplies a fixed valid date, Zagreb time zone and coordinates.
        let save = app.buttons["save-person"]
        XCTAssertTrue(save.isEnabled)
        save.tap()
        let natal = app.descendants(matching: .any)
            .matching(identifier: "natal-results").firstMatch
        XCTAssertTrue(natal.waitForExistence(timeout: 30), "Native natal results did not appear")
        XCTAssertFalse(app.textFields["Adresa servisa (Mac IP:8765)"].exists)
    }

    func testAllSectionsWithLargeText() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing-reset", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        let add = app.buttons["add-person"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let name = app.textFields["person-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Test")
        app.buttons["save-person"].tap()
        let screens = [("natal","natal-results"),("annual","annual-planet-strength"),
                       ("masa","monthly-planet-strength"),("transit","transit-overlay-chart"),
                       ("dasha","dasha-results"),("ashtakavarga","ashtakavarga-results"),
                       ("sahamas","sahama-search"),("tithi","tithi-page")]
        for (screen, id) in screens {
            if screen != "natal" { revealScreen(screen, in: app) }
            let result = app.descendants(matching: .any).matching(identifier: id).firstMatch
            revealResult(result, in: app)
        }
    }

    func testOutOfRangeLatitudeCannotBeSaved() throws {
        let app = freshApp()
        let add = app.buttons["add-person"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let name = app.textFields["person-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Invalid coordinates")
        let latitude = app.textFields["person-latitude"]
        let form: XCUIElement
        if app.collectionViews.firstMatch.exists {
            form = app.collectionViews.firstMatch
        } else if app.tables.firstMatch.exists {
            form = app.tables.firstMatch
        } else if app.scrollViews.firstMatch.exists {
            form = app.scrollViews.firstMatch
        } else {
            form = app
        }
        for _ in 0..<5 {
            if latitude.isHittable { break }
            form.swipeUp()
        }
        XCTAssertTrue(latitude.isHittable, "Latitude field could not be reached in the birth form")
        latitude.tap()
        let existing = latitude.value as? String ?? ""
        latitude.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count) + "100")
        let disabledSave = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == false"),
            object: app.buttons["save-person"]
        )
        XCTAssertEqual(XCTWaiter.wait(for: [disabledSave], timeout: 5), .completed,
                       "Out-of-range latitude must disable saving")
    }

    func testOfflineCityThenTransitComparisonAndAshtakavarga() throws {
        let app = freshApp()
        let add = app.buttons["add-person"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let name = app.textFields["person-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Offline city reference")
        let cityPicker = app.buttons["birthplace-picker"]
        XCTAssertTrue(cityPicker.waitForExistence(timeout: 5))
        if !cityPicker.isHittable { app.swipeUp() }
        cityPicker.tap()
        let search = app.textFields["city-search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Petrinja")
        let city = app.buttons["city-result-3193420"]
        XCTAssertTrue(city.waitForExistence(timeout: 15))
        city.tap()
        let place = app.textFields["person-birthplace"]
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        XCTAssertTrue((place.value as? String ?? "").contains("Petrinja"))
        let save = app.buttons["save-person"]
        XCTAssertTrue(save.isEnabled)
        save.tap()
        let natal = app.descendants(matching: .any).matching(identifier: "natal-results").firstMatch
        XCTAssertTrue(natal.waitForExistence(timeout: 30))
        revealScreen("transit", in: app)
        let overlay = app.descendants(matching: .any).matching(identifier: "transit-overlay-chart").firstMatch
        XCTAssertTrue(overlay.waitForExistence(timeout: 30))
        revealScreen("ashtakavarga", in: app)
        let report = app.descendants(matching: .any).matching(identifier: "ashtakavarga-results").firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 30))
        let signValue = app.descendants(matching: .any).matching(NSPredicate(
            format: "label BEGINSWITH %@ AND label CONTAINS %@", "Ovan, kuća", "bindua"
        )).firstMatch
        revealResult(signValue, in: app)
        XCTAssertTrue(signValue.label.contains("bindua"), "SAV values per sign must remain available")
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "ashtakavarga-total").firstMatch.exists)
        XCTAssertFalse(app.staticTexts["Σ"].exists)
    }

    func testAnnualAndMonthlyReportsShowActiveYogasAndAspectsWithoutModelOrHouseSelection() throws {
        let app = freshApp()
        let add = app.buttons["add-person"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let name = app.textFields["person-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Annual and monthly UI reference")
        let save = app.buttons["save-person"]
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "natal-results")
            .firstMatch.waitForExistence(timeout: 30))
        let sb = app.descendants(matching: .any).matching(identifier: "natal-shadbala").firstMatch
        revealResult(sb, in: app)
        XCTAssertFalse(app.staticTexts["Uchcha Bala · natalna D1 · 0–60 virupa"].exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "natal-planet-strength").firstMatch.exists)
        XCTAssertTrue(sb.staticTexts["SB · Shadbala · natalna D1"].exists)

        revealScreen("annual", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "annual-planet-strength").firstMatch, in: app)
        let annualYogas = app.descendants(matching: .any).matching(identifier: "annual-tajika-aspects").firstMatch
        let annualAspects = app.descendants(matching: .any).matching(identifier: "annual-tajika-aspects").firstMatch
        revealResult(annualYogas, in: app)
        XCTAssertFalse(annualYogas.staticTexts["Nije primjenjivo"].exists)
        XCTAssertFalse(annualYogas.staticTexts["Ne"].exists)
        revealResult(annualAspects, in: app)
        assertNoModelOrQuestionHouseSelector(in: app)

        revealScreen("masa", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "monthly-planet-strength").firstMatch, in: app)
        let monthlyYogas = app.descendants(matching: .any).matching(identifier: "monthly-tajika-aspects").firstMatch
        let monthlyAspects = app.descendants(matching: .any).matching(identifier: "monthly-tajika-aspects").firstMatch
        revealResult(monthlyYogas, in: app)
        XCTAssertFalse(monthlyYogas.staticTexts["Nije primjenjivo"].exists)
        XCTAssertFalse(monthlyYogas.staticTexts["Ne"].exists)
        revealResult(monthlyAspects, in: app)
        assertNoModelOrQuestionHouseSelector(in: app)
    }

    private func revealResult(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["calculation-results-scroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 30), "The calculation report scroll view did not appear")
        _ = element.waitForExistence(timeout: 30)
        for _ in 0..<16 {
            if element.isHittable { break }
            // Changing reports can preserve a vertical scroll position. Move
            // toward an existing offscreen card instead of assuming it is below.
            if element.exists && element.frame.maxY < scroll.frame.minY {
                scroll.swipeDown()
            } else {
                scroll.swipeUp()
            }
        }
        XCTAssertTrue(element.exists, "The expected report card is absent: \(element.identifier)")
        XCTAssertTrue(element.isHittable, "The report card could not be reached: \(element.identifier)")
    }

    private func assertNoModelOrQuestionHouseSelector(in app: XCUIApplication) {
        for label in ["Model vremena", "Kuća Karyeshe"] {
            XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(
                format: "label BEGINSWITH %@", label
            )).firstMatch.exists, "Izvještaj ne zahtijeva odabir \(label)")
        }
    }

    private func revealScreen(_ kind: String, in app: XCUIApplication) {
        let button = app.buttons["screen-\(kind)"]
        if ["dasha", "ashtakavarga", "tithi", "sahamas"].contains(kind), app.buttons["screen-more"].exists {
            let more = app.buttons["screen-more"]
            if !more.isHittable { app.scrollViews["screen-picker"].swipeLeft() }
            more.tap()
        }
        for _ in 0..<6 {
            if button.isHittable { button.tap(); return }
            let tabs = app.scrollViews["screen-picker"].firstMatch
            if tabs.exists { tabs.swipeLeft() } else { app.swipeLeft() }
        }
        XCTAssertTrue(button.isHittable, "Screen \(kind) is not reachable")
        if button.isHittable { button.tap() }
    }
}
