import XCTest

/// The Places report with denied location access, its list equivalent, places without a map position, and the Location
/// row of the entry form. All places are synthetic. Pin positions and map tiles are not asserted here.
@MainActor
final class NativePlacesTests: XCTestCase {
    private let denyTitles = ["Don\u{2019}t Allow", "Don't Allow"]

    private func launchPlaces(store: String = UUID().uuidString) -> XCUIApplication {
        // The Simulator keeps a location answer between tests.
        XCUIApplication().resetAuthorizationStatus(for: .location)
        let app = launchShell(ShellLaunch.english + ["-native-test-store", store, "-native-test-demo"])
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.segmentedControls["native.analytics.range"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func openReport(in app: XCUIApplication) {
        let row = app.shellElement("native.analytics.report.places")
        for _ in 0..<15 where !(row.exists && row.isHittable) {
            app.swipeUp()
            _ = row.waitForExistence(timeout: 1)
        }
        XCTAssertTrue(row.isHittable, "The Places row must exist")
        row.tap()
        XCTAssertTrue(app.shellElement("native.places.total").waitForExistence(timeout: shellTimeout))
    }

    private func answerLocationPrompt(allow: Bool) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let titles = allow ? ["Allow While Using App"] : denyTitles
        for title in titles {
            let button = springboard.buttons[title]
            if button.waitForExistence(timeout: 10) {
                button.tap()
                return
            }
        }
        XCTFail("The location prompt must appear")
    }

    func testListIsTheEquivalentOfTheMapAndNamesPlacesWithoutAPosition() {
        let app = launchPlaces()
        openReport(in: app)
        XCTAssertFalse(app.shellElement("native.places.locationOff").exists, "Not asked is not an off state.")

        app.shellElement("native.places.notOnMap").tap()
        XCTAssertTrue(app.shellElement("native.places.notOnMapPage").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["No place"].exists)
        XCTAssertTrue(app.staticTexts["No map position"].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        app.shellElement("native.places.toggle").tap()
        XCTAssertTrue(app.staticTexts["Central Market"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Corner Cafe"].exists)
        XCTAssertFalse(app.staticTexts["Ticket Kiosk"].exists, "A place without a map position has no map row.")

        app.staticTexts["Central Market"].tap()
        XCTAssertTrue(app.shellElement("native.places.card.total").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.places.card.records").tap()
        XCTAssertTrue(app.staticTexts["Groceries"].firstMatch.waitForExistence(timeout: shellTimeout))
    }

    func testMapAndListPassTheAudit() throws {
        let app = launchPlaces()
        openReport(in: app)
        // MapKit owns the size of its attribution label.
        try app.performAccessibilityAudit(for: [.elementDetection, .hitRegion, .sufficientElementDescription, .trait]) {
            $0.detailedDescription.contains("MKAttributionLabel")
        }

        app.shellElement("native.places.toggle").tap()
        XCTAssertTrue(app.staticTexts["Central Market"].waitForExistence(timeout: shellTimeout))
        try app.performAccessibilityAudit(for: [.elementDetection, .hitRegion, .sufficientElementDescription, .trait])
    }

    func testMoreMenuOpensTheReportWithoutAskingForLocation() {
        let app = launchPlaces()
        app.shellElement("shell.toolbar.more").tap()
        let item = app.buttons["native.analytics.placesReport"]
        XCTAssertTrue(item.waitForExistence(timeout: shellTimeout))
        item.tap()
        XCTAssertTrue(app.shellElement("native.places.total").waitForExistence(timeout: shellTimeout))
        let prompt = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        XCTAssertFalse(prompt.waitForExistence(timeout: 3), "Opening the report must not ask for location.")
    }

    func testDeniedAccessShowsTheOffLineAndKeepsSearchAndSavedPlaces() {
        let app = launchPlaces()
        openReport(in: app)
        app.shellElement("native.places.toggle").tap()
        let record = app.staticTexts["Central Market"]
        XCTAssertTrue(record.waitForExistence(timeout: shellTimeout)); record.tap()
        app.shellElement("native.places.card.records").tap()
        let first = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.overview\\.source\\.[0-9A-F-]+")
        )
        .firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout)); first.tap()

        let row = app.buttons["native.transaction.location"]
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let current = app.buttons["native.record.location.current"]
        XCTAssertTrue(current.waitForExistence(timeout: shellTimeout)); current.tap()
        answerLocationPrompt(allow: false)

        XCTAssertTrue(app.shellElement("native.record.location.off").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(current.exists, "Denied access removes the action.")
        XCTAssertTrue(app.staticTexts["Corner Cafe"].exists, "Saved places stay usable.")
        let name = app.textFields["native.record.location.name"]
        XCTAssertEqual(name.value as? String, "Central Market", "A denied request keeps the name.")
        app.staticTexts["Corner Cafe"].tap()
        app.buttons["native.record.location.done"].tap()
        XCTAssertTrue(waitForLabel(of: row, containing: "Corner Cafe"), row.label)

        // A selected place shows its card on the map, and the list shows the summary with the off line.
        let toggle = app.shellElement("native.places.toggle")
        for _ in 0..<3 where !toggle.exists {
            app.navigationBars.buttons.element(boundBy: 0).tap()
            _ = toggle.waitForExistence(timeout: shellTimeout)
        }
        toggle.tap()
        XCTAssertTrue(app.shellElement("native.places.locationOff").waitForExistence(timeout: shellTimeout))
    }

    func testEntryFormKeepsANewPlaceUntilTheRecordSaves() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Everyday · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        app.buttons["native.entry.inputDone"].tap()

        let row = app.buttons["native.entry.location"]
        // The fixed Save bar stays over the end of the form, and a tap on a row below it reaches Save.
        let bar = app.buttons["native.entry.save"]
        for _ in 0..<6 where !(row.isHittable && row.frame.maxY < bar.frame.minY) { app.swipeUp() }
        XCTAssertTrue(row.label.contains("Add location"), row.label)
        row.tap()
        let name = app.textFields["native.record.location.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        name.typeText("Pier Bakery")
        app.buttons["native.record.location.done"].tap()
        XCTAssertTrue(waitForLabel(of: row, containing: "Pier Bakery"), row.label)

        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))

        openFirstRecord(app)
        let saved = app.buttons["native.transaction.location"]
        XCTAssertTrue(saved.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForLabel(of: saved, containing: "Pier Bakery"), saved.label)
    }

    private func openFirstRecord(_ app: XCUIApplication) {
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]+")
        )
        .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
    }

    private func waitForLabel(of element: XCUIElement, containing text: String) -> Bool {
        let found = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: found, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: shellTimeout) == .completed
    }
}
