import XCTest

final class OfflineFlowTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func freshApp(largeText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        // The app uses a dedicated test defaults suite, preserving real saved people.
        app.launchArguments = ["-ui-testing-reset"]
        // Same instant as testSimulatorFixtureContainsAnnualAndMonthlyPairLabels.
        app.launchEnvironment["JYOTISH_UI_REVIEW_DATE"] = "2026-03-10T12:00:00Z"
        if largeText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        }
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
        let app = freshApp(largeText: true)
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
            if latitude.exists && latitude.isHittable { break }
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
        assertTajikaReport("annual-tajika-aspects", in: app)
        assertNoModelOrQuestionHouseSelector(in: app)

        revealScreen("masa", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "monthly-planet-strength").firstMatch, in: app)
        assertTajikaReport("monthly-tajika-aspects", in: app)
        assertNoModelOrQuestionHouseSelector(in: app)
    }

    private func assertTajikaReport(_ id: String, in app: XCUIApplication) {
        let card = app.descendants(matching: .any).matching(identifier: id).firstMatch
        revealResult(card, in: app)
        let labels = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@", id + "-labels-"
        )).firstMatch
        XCTAssertTrue(labels.waitForExistence(timeout: 5), "Očekivana je barem jedna aktivna oznaka para")
        XCTAssertFalse(card.staticTexts["Nije primjenjivo"].exists)
        XCTAssertFalse(card.staticTexts["Ne"].exists)
    }

    private func revealResult(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["calculation-results-scroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 30), "The calculation report scroll view did not appear")
        _ = element.waitForExistence(timeout: 30)
        for _ in 0..<16 {
            if element.exists && element.isHittable { break }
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
        if ["dasha", "ashtakavarga", "tithi", "sahamas"].contains(kind) {
            let more = app.buttons["screen-more"].firstMatch
            let picker = app.scrollViews["screen-picker"].firstMatch
            for _ in 0..<6 {
                if more.exists && more.isHittable { break }
                picker.swipeLeft()
            }
            XCTAssertTrue(more.isHittable)
            more.tap()
            let titles = ["dasha":"Daše", "ashtakavarga":"Ashtakavarga", "tithi":"Tithi", "sahamas":"Sahame"]
            // Some iOS versions expose a native menu action by title only.
            let action = button.waitForExistence(timeout: 2) ? button : app.buttons[titles[kind]!]
            XCTAssertTrue(action.waitForExistence(timeout: 5))
            action.tap()
            return
        }
        for _ in 0..<6 {
            if button.exists && button.isHittable { button.tap(); return }
            let tabs = app.scrollViews["screen-picker"].firstMatch
            if tabs.exists { tabs.swipeLeft() } else { app.swipeLeft() }
        }
        XCTAssertTrue(button.isHittable, "Screen \(kind) is not reachable")
        if button.isHittable { button.tap() }
    }
}
