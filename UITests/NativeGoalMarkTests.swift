import XCTest

@MainActor
final class NativeGoalMarkTests: XCTestCase {
    func testGoalMarkSpeaksThePercentAndTheReachedState() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Goal backing", opening: "500").goal("Trip", target: "100"),
            ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.goal.row.", "Trip")
        ).firstMatch
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        let mark = app.descendants(matching: .any)["native.goal.mark"]
        XCTAssertTrue(mark.waitForExistence(timeout: shellTimeout))
        guard mark.exists else { return }
        XCTAssertEqual(mark.label, "Trip")
        XCTAssertTrue(speaks("0%", mark), "A goal with no funding must speak 0 percent, not \(mark.value ?? "nil").")
        guard await assign("40", in: app) else { return }
        XCTAssertTrue(speaks("40%", mark), "Funding below the target must speak the new percent.")
        guard await assign("60", in: app) else { return }
        XCTAssertTrue(speaks("Reached", mark), "Funding that reaches the target must speak the reached state.")
    }

    func testGoalMarkKeepsThePercentInTheLifeTimeUnit() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Goal backing", opening: "500").goal("Trip", target: "100"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.goal.row.", "Trip")
        ).firstMatch
        lifeReveal(row, in: app)
        lifeTap(row, in: app)
        let mark = app.descendants(matching: .any)["native.goal.mark"]
        XCTAssertTrue(mark.waitForExistence(timeout: shellTimeout))
        guard mark.exists, await assign("30", in: app) else { return }
        XCTAssertTrue(speaks("30%", mark), "The percent stays a percent in the life-time unit.")
    }

    private func speaks(_ value: String, _ mark: XCUIElement) -> Bool {
        let spoken = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: mark)
        return XCTWaiter().wait(for: [spoken], timeout: shellTimeout) == .completed
    }

    private func assign(_ amount: String, in app: XCUIApplication) async -> Bool {
        let assign = app.buttons["native.goal.assign"]
        lifeReveal(assign, in: app)
        lifeTap(assign, in: app)
        lifeTap(app.buttons["native.goal.assignment.source"], in: app, inSheet: true)
        lifeTap(app.buttons["native.goal.assignment.source.pool"], in: app, inSheet: true)
        lifeType(amount, into: app.textFields["native.goal.assignment.amount"], in: app)
        let save = app.buttons["native.goal.assignment.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return false }
        save.tap()
        let saved = app.shellElement("native.goal.assignment.saved").waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(saved, "The assignment must save.")
        guard saved else { return false }
        app.buttons["native.goal.assignment.done"].tap()
        return true
    }
}
