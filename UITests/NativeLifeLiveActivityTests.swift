import XCTest

@MainActor
final class NativeLifeLiveActivityTests: XCTestCase {
    private let start = "Show on Lock Screen"
    private let stop = "Stop Lock Screen activity"

    func testShoppingListStartsAndEndsItsLockScreenActivity() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.list"], in: app)
        lifeType("Weekly shop", into: app.textFields["native.life.list.name"], in: app)
        lifeTap(app.buttons["native.life.list.save"], in: app)
        let list = lifeRow("native.life.list.row.", containing: "Weekly shop", in: app)
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout))
        list.tap()
        assertActivityControl(app.buttons["native.life.list.activity"], in: app)
    }

    func testWeekendBudgetStartsAndEndsItsLockScreenActivity() {
        let app = launchLifeExample()
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
        lifeTap(app.buttons["native.life.new.window"], in: app)
        lifeType("Lake weekend", into: app.textFields["native.life.window.name"], in: app)
        lifeTap(app.buttons["native.life.window.save"], in: app)
        XCTAssertTrue(app.buttons["native.life.window.save"].waitForNonExistence(timeout: shellTimeout))
        let window = lifeRow("native.life.window.row.", containing: "Lake weekend", in: app)
        lifeReveal(window, in: app)
        XCTAssertTrue(window.waitForExistence(timeout: shellTimeout))
        window.tap()
        assertActivityControl(app.buttons["native.life.window.activity"], in: app)
    }

    private func assertActivityControl(_ control: XCUIElement, in app: XCUIApplication) {
        lifeReveal(control, in: app)
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout), "The page must offer the Lock Screen activity.")
        XCTAssertEqual(control.label, start)
        control.tap()
        XCTAssertTrue(waitForShell(control, property: "label", equals: stop), "The activity must start.")
        XCTAssertFalse(app.staticTexts["native.life.list.activity.off"].exists)
        control.tap()
        XCTAssertTrue(waitForShell(control, property: "label", equals: start), "The activity must end.")
    }
}
