import XCTest

@MainActor
final class NativeHabitTests: XCTestCase {
    private func open(_ app: XCUIApplication) {
        openPlanningLink("native.life.open", page: "native.life.tools", in: app)
    }

    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        open(app)
    }

    private func tapListed(_ element: XCUIElement, in app: XCUIApplication) {
        lifeReveal(element, in: app)
        lifeTap(element, in: app)
    }

    private func waitListed(
        _ element: XCUIElement, contains text: String, _ message: String, in app: XCUIApplication
    ) {
        lifeReveal(element, in: app)
        lifeWaitLabel(element, contains: text, message)
    }

    func testHabitUsualCostStreakAndPauseSurviveRelaunch() {
        let app = launchLifeExample()
        open(app)
        tapListed(app.buttons["native.life.new.habit"], in: app)
        lifeType("Synthetic tea", into: app.textFields["native.life.habit.name"], in: app, inSheet: true)
        lifeType("4", into: app.textFields["native.life.habit.baseline"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.habit.save"], in: app, inSheet: true)
        tapListed(lifeRow("native.life.habit.row.", containing: "Synthetic tea", in: app), in: app)

        tapListed(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.life.habit.slot.")).firstMatch,
            in: app)
        lifeTap(app.buttons["Avoided"], in: app, inSheet: true)
        lifeTap(app.buttons["native.life.outcome.save"], in: app, inSheet: true)
        let cost = app.shellElement("native.life.habit.cost")
        waitListed(cost, contains: "4.00", "One avoided occurrence at a usual cost of 4 must estimate 4.", in: app)
        let streak = app.shellElement("native.life.habit.streak")
        waitListed(streak, contains: "1", "The streak must count the occurrence.", in: app)
        lifeRetain("Habit with an avoided occurrence", in: app)

        tapListed(app.buttons["native.life.habit.pause.add"], in: app)
        lifeTap(app.buttons["native.life.pause.save"], in: app, inSheet: true)
        let pause = app.shellElement("native.life.habit.pause.row")
        lifeReveal(pause, in: app)
        XCTAssertTrue(pause.waitForExistence(timeout: shellTimeout), "A saved pause must show in the habit.")

        relaunch(app)
        tapListed(lifeRow("native.life.habit.row.", containing: "Synthetic tea", in: app), in: app)
        waitListed(app.shellElement("native.life.habit.cost"), contains: "4.00", "The estimate must stay.", in: app)
        lifeReveal(app.shellElement("native.life.habit.pause.row"), in: app)
        XCTAssertTrue(
            app.shellElement("native.life.habit.pause.row").waitForExistence(timeout: shellTimeout),
            "The pause must stay after a relaunch.")

        let kept = app.shellElement("native.life.habit.pause.row")
        kept.swipeLeft()
        app.buttons["Resume"].firstMatch.tap()
        XCTAssertTrue(kept.waitForNonExistence(timeout: shellTimeout), "Resume must remove the pause.")
        waitListed(app.shellElement("native.life.habit.cost"), contains: "4.00", "Resume keeps the estimate.", in: app)
        waitListed(app.shellElement("native.life.habit.streak"), contains: "1", "Resume keeps the streak.", in: app)

        relaunch(app)
        tapListed(lifeRow("native.life.habit.row.", containing: "Synthetic tea", in: app), in: app)
        waitListed(app.shellElement("native.life.habit.cost"), contains: "4.00", "The estimate must stay.", in: app)
        XCTAssertFalse(app.shellElement("native.life.habit.pause.row").exists, "The resumed habit has no pause.")
        archiveAndShowAgain(app)
    }

    private func archiveAndShowAgain(_ app: XCUIApplication) {
        let archive = app.buttons["native.life.habit.archive"]
        tapListed(archive, in: app)
        lifeWaitLabel(archive, contains: "Restore", "The habit must be archived.")
        lifeBack(in: app)
        let filter = app.switches["native.life.filter"]
        lifeReveal(filter, in: app)
        XCTAssertTrue(filter.waitForExistence(timeout: shellTimeout), "An archived habit must show the switch.")
        let row = lifeRow("native.life.habit.row.", containing: "Synthetic tea", in: app)
        XCTAssertFalse(row.exists, "An archived habit is not on the page while the switch is off.")
        setShellSwitch(filter, to: "1")
        waitListed(row, contains: "Archived", "The switch must show the archived habit with its state.", in: app)
    }
}
