import XCTest

@MainActor
final class NativeTripCreationTests: XCTestCase {
    func testATripFromPlanningKeepsItsEditsAfterARelaunch() {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        openTripForm(in: app)
        XCTAssertTrue(app.shellElement("native.overview.trip.currency").label.contains("EUR"))
        let name = app.textFields["native.overview.trip.name"]
        name.tap(); name.typeText("Harbour concert")
        app.buttons["native.overview.trip.name.done"].tap()
        let budget = app.textFields["native.overview.trip.budget"]
        budget.tap(); budget.typeText("120")
        app.buttons["native.overview.trip.budget.done"].tap()
        let save = app.buttons["native.overview.trip.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.editor").waitForNonExistence(timeout: shellTimeout))

        openTrip("Harbour concert", in: app)
        app.buttons["native.overview.trip.edit"].tap()
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Harbour concert")
        XCTAssertEqual(budget.value as? String, "120")
        name.tap(); name.typeText(" two")
        app.buttons["native.overview.trip.name.done"].tap()
        let edited = name.value as? String ?? ""
        XCTAssertTrue(edited.contains(" two"), edited)
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(app.navigationBars[edited].waitForExistence(timeout: shellTimeout))

        app.terminate(); app.launch()
        openTrip(edited, in: app)
        XCTAssertTrue(app.navigationBars[edited].waitForExistence(timeout: shellTimeout))
    }

    func testASecondTripFromPlanningShowsInTheTripsListOfPlanning() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openTripForm(in: app)
        let save = app.buttons["native.overview.trip.save"]
        let reason = app.shellElement("native.overview.trip.error")
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(reason.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(reason.label, "Enter a name.")
        let name = app.textFields["native.overview.trip.name"]
        name.tap(); name.typeText("Harbour concert")
        app.buttons["native.overview.trip.name.done"].tap()
        save.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.editor").exists, "An empty budget keeps the form open.")
        XCTAssertEqual(reason.label, "Enter a budget.")
        let budget = app.textFields["native.overview.trip.budget"]
        budget.tap(); budget.typeText("500")
        app.buttons["native.overview.trip.budget.done"].tap()
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.editor").waitForNonExistence(timeout: shellTimeout))

        let card = app.buttons["native.planning.trip.card"]
        reveal(card, in: app)
        let all = app.buttons["native.planning.trips"]
        reveal(all, in: app); all.tap()
        for trip in ["Tbilisi trip", "Harbour concert"] {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", trip)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "\(trip) must show in Trips and events.")
        }
    }

    func testAnUnchangedTripFormClosesAndAChangedFormAsks() {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        openTripForm(in: app)
        let editor = app.shellElement("native.overview.trip.editor")
        app.navigationBars.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: shellTimeout), "An unchanged form closes at once.")

        openTripForm(in: app)
        let name = app.textFields["native.overview.trip.name"]
        name.tap(); name.typeText("Draft")
        app.buttons["native.overview.trip.name.done"].tap()
        app.navigationBars.buttons["Cancel"].firstMatch.tap()
        let keep = app.buttons["Keep editing"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout), "A changed form must ask.")
        keep.tap()
        XCTAssertEqual(name.value as? String, "Draft")
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            if element.exists && element.frame.maxY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element.identifier) must show on Planning.")
    }

    private func openTrip(_ name: String, in app: XCUIApplication) {
        selectShellRoot(.analytics, in: app)
        let trips = app.buttons["native.analytics.trips"].firstMatch
        showCoreControl(trips, in: app); trips.tap()
        let trip = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        XCTAssertTrue(trip.waitForExistence(timeout: shellTimeout), "The trip must show in Trips and events.")
        trip.tap()
        XCTAssertTrue(app.buttons["native.overview.trip.edit"].waitForExistence(timeout: shellTimeout))
    }

    private func openTripForm(in app: XCUIApplication) {
        selectShellRoot(.planning, in: app)
        revealRootMoreItem("native.planning.more.trip", in: app).tap()
        XCTAssertTrue(app.textFields["native.overview.trip.name"].waitForExistence(timeout: shellTimeout))
    }
}
