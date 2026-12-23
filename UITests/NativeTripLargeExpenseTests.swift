import XCTest

@MainActor
extension NativeEntryTests {
    func testALargeExpenseOfTodayCanCountEvenlyOverTheDaysLeft() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        createLongTrip(in: app)
        let card = app.buttons["native.planning.trip.card"]
        for _ in 0..<8 where !(card.exists && card.isHittable) { app.swipeUp() }
        XCTAssertTrue(card.label.contains("Available today"), card.label)
        capture(app, name: "trip-card")
        card.tap()
        let today = app.shellElement("native.overview.trip.today")
        XCTAssertTrue(today.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.overview.trip.large"].exists, "No expense of today, no choice.")
        capture(app, name: "trip-day")

        await addTripExpense("1000", in: app)
        XCTAssertTrue(app.shellElement("native.overview.trip.today.over").waitForExistence(timeout: shellTimeout))
        let large = app.buttons["native.overview.trip.large"]
        XCTAssertTrue(large.label.contains("Today only"), large.label)
        capture(app, name: "trip-day-over")

        large.tap()
        let even = app.buttons["native.overview.trip.large.even"]
        XCTAssertTrue(even.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.overview.trip.large.today"].isSelected)
        XCTAssertTrue(even.label.contains("Each later day"), even.label)
        even.tap()
        XCTAssertTrue(even.isSelected)
        capture(app, name: "trip-large-expense")
        app.buttons["native.overview.trip.large.save"].tap()
        XCTAssertTrue(even.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(large.label.contains("Evenly over the days left"), large.label)
        XCTAssertFalse(app.shellElement("native.overview.trip.today.over").exists)
        capture(app, name: "trip-day-even")
    }

    private func createLongTrip(in app: XCUIApplication) {
        selectShellRoot(.planning, in: app)
        revealRootMoreItem("native.planning.more.trip", in: app).tap()
        let name = app.textFields["native.overview.trip.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Harbour")
        app.buttons["native.overview.trip.name.done"].tap()
        let budget = app.textFields["native.overview.trip.budget"]
        budget.tap(); budget.typeText("3000")
        app.buttons["native.overview.trip.budget.done"].tap()
        app.datePickers.element(boundBy: 1).tap()
        let next = app.buttons["Next Month"]
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout)); next.tap()
        app.staticTexts["15"].firstMatch.tap()
        app.navigationBars.firstMatch.tap()
        let save = app.buttons["native.overview.trip.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout)); save.tap()
        XCTAssertTrue(app.shellElement("native.overview.trip.editor").waitForNonExistence(timeout: shellTimeout))
    }

    private func addTripExpense(_ amount: String, in app: XCUIApplication) async {
        let add = app.buttons["native.overview.trip.addRecord"]
        for _ in 0..<8 where !(add.exists && add.isHittable) { app.swipeUp() }
        add.tap()
        XCTAssertTrue(app.textFields["native.entry.amount"].waitForExistence(timeout: shellTimeout))
        chooseAccount(app)
        app.textFields["native.entry.amount"].tap(); app.textFields["native.entry.amount"].typeText(amount)
        await finishAmountInput(in: app)
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        let today = app.shellElement("native.overview.trip.today")
        for _ in 0..<8 where !(today.exists && today.isHittable) { app.swipeDown() }
    }
}
