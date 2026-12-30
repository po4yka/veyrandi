import XCTest

@MainActor
final class NativeOverviewLeftTests: XCTestCase {
    func testLeftShowsEachDayReadsAnotherDayAndOpensTheSameAmount() async {
        let store = UUID().uuidString
        print("VEYRANDI_LEFT_STORE \(store)")
        let book = NativeTestBook(currency: "EUR").account("Main", opening: "2000").expense("120")
        let app = launchPreparedShell(book, store: store, ShellLaunch.english)
        await createBudget(in: app)
        shellTabButton(.overview, in: app).tap()
        let left = app.buttons["native.overview.left"]
        XCTAssertTrue(left.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(left.label.hasPrefix("Left in the budget: Food"), left.label)
        XCTAssertTrue(left.label.contains("480.00"), left.label)
        XCTAssertTrue(left.label.contains(" a day"), left.label)
        XCTAssertTrue(left.label.contains("Until "), left.label)
        let threads = app.shellElement("native.planning.lead.reserve")
        XCTAssertTrue(threads.waitForExistence(timeout: shellTimeout))
        let today = threads.value as? String ?? ""
        threads.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.3)).tap()
        let other = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", today), object: threads)
        XCTAssertEqual(XCTWaiter().wait(for: [other], timeout: shellTimeout), .completed, "A tap reads another day.")
        XCTAssertTrue((threads.value as? String ?? "").contains(" left"), threads.value as? String ?? "")
        attachScreenshot(app, "Overview left under the budget")
        left.tap()
        XCTAssertTrue(app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout))
        let same = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "480.00"))
        XCTAssertTrue(same.firstMatch.waitForExistence(timeout: shellTimeout), "The budget shows the same amount.")
    }

    private func createBudget(in app: XCUIApplication) async {
        shellTabButton(.planning, in: app).tap()
        let new = revealRootMoreItem("native.budget.new", in: app)
        XCTAssertTrue(new.waitForExistence(timeout: shellTimeout))
        new.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Food")
        await selectNativeBudgetEuro(after: name, raw: "Food", in: app)
        let limit = app.textFields["native.budget.limit"]
        limit.tap()
        XCTAssertTrue(app.keyboards.keys["1"].waitForExistence(timeout: shellTimeout))
        limit.typeText("600")
        await completeNativeBudgetInput(limit, raw: "600", in: app, numeric: true)
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.done"].tap()
        XCTAssertTrue(app.shellElement("native.budget.saved").waitForNonExistence(timeout: shellTimeout))
    }

    private func attachScreenshot(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
