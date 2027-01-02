import XCTest

final class OfflineFlowTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func freshApp(largeText: Bool = false, dark: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        // The app uses a dedicated test defaults suite, preserving real saved people.
        app.launchArguments = ["-ui-testing-reset"]
        // Same instant as testSimulatorFixtureContainsAnnualAndMonthlyPairLabels.
        app.launchEnvironment["JYOTISH_UI_REVIEW_DATE"] = "2026-03-10T12:00:00Z"
        app.launchEnvironment["JYOTISH_UI_THEME"] = dark ? "Dark" : "Light"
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
                       ("sahamas","sahama-search"),("jaimini","jaimini-karakas")]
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
        name.typeText("Invalid coordinates\n")
        let latitude = app.textFields["person-latitude"].firstMatch
        let form = app.collectionViews.firstMatch
        for _ in 0..<4 {
            if latitude.exists && latitude.isHittable { break }
            // Start the drag above the software keyboard on compact iPhones.
            let surface = form.exists ? form : app
            let start = surface.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.40))
            let end = surface.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.15))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        guard latitude.exists && latitude.isHittable else {
            return XCTFail("Latitude field could not be reached in the birth form")
        }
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
        // Wait for the real initial suggestions before typing. This cold start
        // builds the entire alias index once, sometimes for tens of seconds in CI.
        let firstSuggestion = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "city-result-"
        )).firstMatch
        XCTAssertTrue(firstSuggestion.waitForExistence(timeout: 120))
        search.tap()
        search.typeText("Petrinja")
        let city = app.buttons["city-result-3193420"].firstMatch
        XCTAssertTrue(city.waitForExistence(timeout: 60))
        XCTAssertTrue(city.label.contains("Petrinja"))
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
        assertMoonDetails("Swati · pada 4 · vladar Rahu", navamsha: "Ribe", in: app)
        let sb = app.descendants(matching: .any).matching(identifier: "natal-shadbala").firstMatch
        revealResult(sb, in: app)
        XCTAssertFalse(app.staticTexts["Uchcha Bala · natalna D1 · 0–60 virupa"].exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "natal-planet-strength").firstMatch.exists)
        XCTAssertEqual(sb.label, "SB · Shadbala · natalna D1")

        revealScreen("annual", in: app)
        assertMoonDetails("Rohini · pada 2 · vladar Mjesec", navamsha: "Bik", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "annual-planet-strength").firstMatch, in: app)
        assertTajikaReport("annual-tajika-aspects", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "annual-patyamsa").firstMatch, in: app)
        XCTAssertFalse(app.staticTexts["Mudda daše"].exists)
        assertNoModelOrQuestionHouseSelector(in: app)

        revealScreen("masa", in: app)
        assertMoonDetails("Ashlesha · pada 1 · vladar Merkur", navamsha: "Strijelac", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "monthly-planet-strength").firstMatch, in: app)
        assertTajikaReport("monthly-tajika-aspects", in: app)
        revealResult(app.descendants(matching: .any).matching(identifier: "monthly-patyamsa").firstMatch, in: app)
        XCTAssertFalse(app.staticTexts["Mudda daše"].exists)
        assertNoModelOrQuestionHouseSelector(in: app)
    }

    private func assertMoonDetails(_ nakshatra: String, navamsha: String, in app: XCUIApplication) {
        let row = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@ AND label CONTAINS %@ AND label CONTAINS %@",
            "Mjesec", nakshatra, "Navamša (D9) · " + navamsha
        )).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 30), "Mjesec · \(nakshatra) · D9 \(navamsha)")
    }

    private func assertTajikaReport(_ id: String, in app: XCUIApplication) {
        let card = app.descendants(matching: .any).matching(identifier: id).firstMatch
        revealResult(card, in: app)
        let labels = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@", id + "-labels-"
        )).firstMatch
        XCTAssertTrue(labels.waitForExistence(timeout: 5), "Očekivana je barem jedna aktivna oznaka para")
        let report = app.otherElements.containing(.staticText, identifier: id).allElementsBoundByIndex.last ?? card
        XCTAssertFalse(report.staticTexts["Nije primjenjivo"].exists)
        XCTAssertFalse(report.staticTexts["Ne"].exists)
    }

    private func revealResult(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["calculation-results-scroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 30), "The calculation report scroll view did not appear")
        guard element.waitForExistence(timeout: 45) else {
            return XCTFail("Expected report content did not load: \(element)")
        }
        // Never ask XCTest for a hit point outside the window. iOS 18 may
        // throw instead of returning false, even for an existing element.
        let viewport = scroll.frame.intersection(app.frame).insetBy(dx: 0, dy: 6)
        for _ in 0..<24 {
            let frame = element.frame
            if !frame.isEmpty && viewport.intersects(frame) && element.isHittable { return }
            if frame.isEmpty || frame.minY > viewport.maxY + viewport.height {
                scroll.swipeUp()
            } else if frame.maxY < viewport.minY - viewport.height {
                scroll.swipeDown()
            } else {
                // Short drags near a heading avoid jumping over it in both directions.
                let above = frame.midY < viewport.midY
                let top = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.24))
                let bottom = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.76))
                (above ? top : bottom).press(forDuration: 0.05, thenDragTo: above ? bottom : top,
                                            withVelocity: .slow, thenHoldForDuration: 0.15)
            }
        }
        XCTFail("Report content is not reachable: \(element)")
    }

    private func assertNoModelOrQuestionHouseSelector(in app: XCUIApplication) {
        for label in ["Model vremena", "Kuća Karyeshe"] {
            XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(
                format: "label BEGINSWITH %@", label
            )).firstMatch.exists, "Izvještaj ne zahtijeva odabir \(label)")
        }
    }

    private func revealScreen(_ kind: String, in app: XCUIApplication) {
        let strip = app.scrollViews["screen-picker"].firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: 10))
        let button = app.buttons["screen-\(kind)"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        let viewport = strip.frame.intersection(app.frame)
        for _ in 0..<18 {
            let frame = button.frame
            if !frame.isEmpty && viewport.contains(CGPoint(x: frame.midX, y: frame.midY)) && button.isHittable {
                button.tap()
                return
            }
            // Short drags avoid overshooting a single tab on a small device.
            let right = frame.midX > viewport.midX
            let a = strip.coordinate(withNormalizedOffset: CGVector(dx: right ? 0.78 : 0.22, dy: 0.5))
            let b = strip.coordinate(withNormalizedOffset: CGVector(dx: right ? 0.22 : 0.78, dy: 0.5))
            a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTFail("Unreachable tab \(kind)")
    }

    private func capture(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    func testTopTabsAndJaiminiRoundTrip() throws {
        let app = freshApp()
        let people = app.buttons["people"]
        XCTAssertTrue(people.waitForExistence(timeout: 10))
        let title = app.staticTexts["app-title"]
        XCTAssertEqual(title.frame.midX, app.frame.midX, accuracy: 2)
        let top = title.frame.minY
        let first = app.buttons["screen-natal"]
        XCTAssertEqual(first.frame.minX, app.frame.minX + 16, accuracy: 2)
        XCTAssertEqual(first.frame.height, 48, accuracy: 3)
        XCTAssertLessThan(first.frame.midX, app.buttons["screen-dasha"].frame.midX)
        XCTAssertFalse(app.buttons["screen-more"].exists)
        for key in ["screen-tithi", "screen-hora"] { XCTAssertFalse(app.buttons[key].exists) }

        app.buttons["add-person"].tap()
        let field = app.textFields["person-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Probna osoba")
        app.buttons["save-person"].tap()
        let natal = app.descendants(matching: .any).matching(identifier: "natal-results").firstMatch
        XCTAssertTrue(natal.waitForExistence(timeout: 30))
        people.tap()
        let saved = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "saved-person-")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        saved.tap()
        XCTAssertTrue(natal.waitForExistence(timeout: 10))
        capture("Karte")
        app.scrollViews["calculation-results-scroll"].firstMatch.swipeUp()
        XCTAssertEqual(title.frame.minY, top, accuracy: 1)
        revealScreen("jaimini", in: app)
        let segments = app.segmentedControls["jaimini-pages"].firstMatch
        XCTAssertTrue(segments.waitForExistence(timeout: 30))
        XCTAssertEqual(segments.buttons.allElementsBoundByIndex.map(\.label), ["Karake", "Argale"])
        XCTAssertTrue(segments.buttons["Karake"].isSelected)
        capture("Jaimini")
        let ak = app.buttons["karaka-AK"].firstMatch
        revealResult(ak, in: app)
        ak.tap()
        let action = app.buttons["show-argalas"].firstMatch
        for _ in 0..<4 {
            if action.exists && action.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(action.isHittable)
        action.tap()
        let origin = app.buttons["argala-origin"].firstMatch
        XCTAssertTrue(origin.waitForExistence(timeout: 10))
        XCTAssertTrue(origin.label.hasPrefix("AK · "))
        let previous = origin.label
        XCTAssertTrue(segments.buttons["Argale"].isSelected)
        for position in [2, 4, 11, 5] {
            XCTAssertTrue(app.buttons["argala-pair-\(position)"].exists)
        }
        capture("Jaimini – Argale")
        revealScreen("natal", in: app)
        XCTAssertTrue(natal.waitForExistence(timeout: 30))
        revealScreen("jaimini", in: app)
        XCTAssertTrue(origin.waitForExistence(timeout: 10))
        XCTAssertEqual(origin.label, previous)
        XCTAssertTrue(segments.buttons["Argale"].isSelected)
    }

    func testDarkHeaderAndArgalas() throws {
        let app = freshApp(dark: true)
        XCTAssertTrue(app.buttons["add-person"].waitForExistence(timeout: 10))
        app.buttons["add-person"].tap()
        let field = app.textFields["person-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Probna osoba")
        app.buttons["save-person"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "natal-results")
            .firstMatch.waitForExistence(timeout: 30))
        capture("Karte – tamna tema")
        revealScreen("jaimini", in: app)
        let segments = app.segmentedControls["jaimini-pages"].firstMatch
        revealResult(segments, in: app)
        segments.buttons["Argale"].tap()
        let pair = app.buttons["argala-pair-2"].firstMatch
        revealResult(pair, in: app)
        pair.tap()
        capture("Argale – tamna tema")
    }
}
