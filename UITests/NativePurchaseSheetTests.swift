import XCTest

/// Each sheet of Purchase decisions opens and stays open. A sheet on a section of a list reaches its header, rows, and
/// footer, and then closes itself. The example store has EUR accounts, September expenses, and a goal in EUR.
@MainActor
final class NativePurchaseSheetTests: XCTestCase {
    func testAddChallengeStaysOpen() {
        let app = openPage()
        let add = app.buttons["native.purchases.challenge.add"]
        lifeReveal(add, in: app)
        tapCapsule(add)
        assertStaysOpen(app.navigationBars["Add challenge"])
    }

    func testDecisionAndMoveToGoalStayOpen() {
        let app = openPage()
        let add = app.buttons["native.purchases.wait.add"]
        lifeReveal(add, in: app)
        tapCapsule(add)
        let form = app.navigationBars["Add to waiting list"]
        assertStaysOpen(form)
        lifeType("Headphones", into: app.textFields["native.purchases.wait.name"], in: app)
        lifeType("240", into: app.textFields["native.purchases.wait.price"], in: app)
        app.buttons["native.purchases.wait.save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: shellTimeout), "The form closes after Save.")

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Headphones")).firstMatch
        lifeReveal(row, in: app)
        row.tap()
        assertStaysOpen(app.navigationBars["Decide"])

        let skip = app.buttons["Skip"]
        lifeReveal(skip, in: app, inSheet: true)
        skip.tap()
        lifeChoose(
            app.shellElement("native.purchases.wait.goal"),
            option: NSPredicate(format: "label CONTAINS %@", "Emergency fund"), in: app)
        let move = app.buttons["native.purchases.wait.moveToGoal"]
        lifeReveal(move, in: app, inSheet: true)
        move.tap()
        assertStaysOpen(app.navigationBars["Assign cash"])
    }

    func testReviewStaysOpen() {
        let app = openPage()
        let patterns = app.buttons["native.purchases.patterns"]
        lifeReveal(patterns, in: app)
        patterns.tap()
        // Housing has a 702.00 expense on 1 September, so its review is due by the reference day.
        let category = app.switches["Housing"]
        lifeReveal(category, in: app)
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        category.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let selected = expectation(for: NSPredicate(format: "value == '1'"), evaluatedWith: category)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: shellTimeout), .completed, "Housing must be selected.")
        app.navigationBars.buttons["BackButton"].tap()

        let review = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.purchases.review.")).firstMatch
        lifeReveal(review, in: app)
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout), "A September expense must be due for review.")
        review.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        assertStaysOpen(app.switches["Return window"])
    }

    func testWalletConfirmStaysOpen() {
        let app = openPage(["-native-test-wallet-payment"])
        let confirm = app.buttons["Confirm"].firstMatch
        lifeReveal(confirm, in: app)
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "The Wallet payment must wait for review.")
        confirm.tap()
        assertStaysOpen(app.navigationBars["Synthetic Cafe"])
    }

    func testHiddenCommitmentRowsMaskTheirAmounts() {
        let app = openPage()
        let add = app.buttons["native.purchases.commitment.add"]
        lifeReveal(add, in: app)
        tapCapsule(add)
        lifeChoose(
            app.shellElement("native.purchases.commitment.kind"),
            option: NSPredicate(format: "label == %@", "Wait before buying"), in: app)
        lifeType("200", into: app.textFields["native.purchases.commitment.amount"], in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        let wait = NSPredicate(format: "label BEGINSWITH %@", "Wait 14 days at")
        let cap = NSPredicate(format: "label BEGINSWITH %@", "Housing: at most")
        let shown = app.buttons.matching(wait).firstMatch
        lifeReveal(shown, in: app)
        XCTAssertTrue(shown.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(shown.label.contains("200"), shown.label)
        lifeReveal(add, in: app)
        tapCapsule(add)
        lifeType("100", into: app.textFields["native.purchases.commitment.amount"], in: app)
        lifeChoose(
            app.shellElement("native.purchases.commitment.category"),
            option: NSPredicate(format: "label == %@", "Housing"), in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        XCTAssertTrue(app.buttons.matching(cap).firstMatch.waitForExistence(timeout: shellTimeout))

        app.navigationBars.buttons["BackButton"].tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        for predicate in [wait, cap] {
            let masked = app.buttons.matching(predicate).firstMatch
            lifeReveal(masked, in: app)
            XCTAssertTrue(masked.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(masked.label.contains("••••"), masked.label)
        }
    }

    private func openPage(_ arguments: [String] = []) -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + arguments)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        return app
    }

    /// A self-closing sheet appears and leaves within about a second.
    private func assertStaysOpen(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), "\(element) must open.", line: line)
        XCTAssertFalse(element.waitForNonExistence(timeout: 3), "\(element) must stay open.", line: line)
    }

    /// An action capsule fills the left part of its row, and the element has the frame of the row.
    private func tapCapsule(_ element: XCUIElement) {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
    }
}
