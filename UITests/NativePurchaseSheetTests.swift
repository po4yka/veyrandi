import XCTest

/// Each sheet of the purchase decisions page stays open until the person closes it. An example book.
@MainActor
final class NativePurchaseSheetTests: XCTestCase {
    func testAddChallengeStaysOpen() async {
        let app = await purchases()
        tap(app.buttons["native.purchases.challenge.add"], in: app)
        stays(app.buttons["native.purchases.challenge.save"])
    }

    func testAddCommitmentStaysOpen() async {
        let app = await purchases()
        tap(app.buttons["native.purchases.commitment.add"], in: app)
        stays(app.buttons["native.purchases.commitment.save"])
    }

    func testReviewStaysOpen() async {
        let app = await purchases()
        tap(app.buttons["native.purchases.patterns"], in: app)
        let groceries = app.switches["Groceries"]
        reveal(groceries, in: app)
        setShellSwitch(groceries, to: "1")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "64.35")).firstMatch, in: app)
        stays(app.buttons["Save"])
    }

    func testWalletConfirmStaysOpen() async {
        let app = await purchases(extra: ["-native-test-wallet-payment"])
        tap(app.buttons["Confirm"], in: app)
        stays(app.buttons["native.purchases.wallet.confirm"])
    }

    func testDecideAndMoveToGoalStayOpenThroughTheirActions() async {
        let app = await purchases()
        await skipWait(in: app)
        tap(app.shellElement("native.purchases.wait.goal"), in: app)
        app.buttons["Emergency fund"].firstMatch.tap()
        tap(app.buttons["native.purchases.wait.moveToGoal"], in: app)
        stays(app.shellElement("native.goal.assignment.form"))
    }

    /// A store with its own account and goal: the example book has a fixed day, and an assignment needs the real day.
    func testFundingFromASkippedWaitCountsAsMoved() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(in: app)
        selectShellRoot(.planning, in: app)
        await createGoal(in: app)
        tap(app.buttons["native.purchases.open"], in: app)
        await skipWait(in: app)
        tap(app.shellElement("native.purchases.wait.goal"), in: app)
        app.buttons["Trip"].firstMatch.tap()
        tap(app.buttons["native.purchases.wait.moveToGoal"], in: app)
        stays(app.shellElement("native.goal.assignment.form"))

        tap(app.buttons["native.goal.assignment.source"], in: app)
        let account = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.goal.assignment.source.",
                "Goal backing")
        ).firstMatch
        tap(account, in: app)
        let save = app.buttons["native.goal.assignment.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.goal.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.assignment.done"].tap()
        XCTAssertTrue(app.staticTexts["Moved to goal"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.purchases.wait.moveToGoal"].exists)
        retain("Decide sheet after the funding", in: app)
    }

    /// Starts a wait, opens it, and takes the actions that change the rows behind the Decide sheet.
    private func skipWait(in app: XCUIApplication) async {
        tap(app.buttons["native.purchases.wait.add"], in: app)
        let name = app.textFields["native.purchases.wait.name"]
        stays(name)
        name.tap(); name.typeText("Headphones")
        let price = app.textFields["native.purchases.wait.price"]
        price.tap(); price.typeText("30")
        let start = app.buttons["native.purchases.wait.save"]
        let ready = await waitForNativeAction(start, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        start.tap()

        let row = app.buttons.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.purchases.wait.", "Headphones")
        ).firstMatch
        tap(row, in: app)
        let decide = app.navigationBars["Decide"]
        stays(decide)
        tap(app.buttons["Wait 1 more day"], in: app)
        stays(decide)
        tap(app.buttons["Skip"], in: app)
        stays(decide)
    }

    private func createAccount(in app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Goal backing")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        _ = waitForNativeKeyboard(in: app)
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    private func createGoal(in app: XCUIApplication) async {
        chooseRootMoreItem("native.goal.new", in: app)
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Trip")
        guard await NativeGoalInputReflow.selectEuros(name: "Trip", in: app, test: self) else { return }
        let amount = app.textFields["native.goal.amount"]
        amount.tap(); amount.typeText("300")
        let save = app.buttons["native.goal.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
    }

    func testHiddenCommitmentRowsMaskTheirAmounts() async {
        let app = await purchases()
        let add = app.buttons["native.purchases.commitment.add"]
        tap(add, in: app)
        lifeChoose(
            app.shellElement("native.purchases.commitment.kind"),
            option: NSPredicate(format: "label == %@", "Wait before buying"), in: app)
        lifeType("200", into: app.textFields["native.purchases.commitment.amount"], in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        let wait = NSPredicate(format: "label BEGINSWITH %@", "Wait 14 days at")
        let cap = NSPredicate(format: "label BEGINSWITH %@", "Housing: at most")
        let shown = app.buttons.matching(wait).firstMatch
        reveal(shown, in: app)
        XCTAssertTrue(shown.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(shown.label.contains("200"), shown.label)
        tap(add, in: app)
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
        tap(app.buttons["native.purchases.open"], in: app)
        for predicate in [wait, cap] {
            let masked = app.buttons.matching(predicate).firstMatch
            reveal(masked, in: app)
            XCTAssertTrue(masked.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(masked.label.contains("••••"), masked.label)
        }
    }

    /// The purchase decisions page of a new example book.
    private func purchases(extra: [String] = []) async -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + extra)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        tap(app.buttons["native.purchases.open"], in: app)
        XCTAssertTrue(app.buttons["native.purchases.check"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func tap(_ element: XCUIElement, in app: XCUIApplication) {
        reveal(element, in: app)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), element.description)
        element.tap()
    }

    /// The element appears and is still there two seconds later: a sheet that closes itself does so at once.
    private func stays(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), file: file, line: line)
        XCTAssertFalse(element.waitForNonExistence(timeout: 2), "The sheet closed itself.", file: file, line: line)
    }

    /// Short drags, because a swipe can carry a row past the visible part of a short list or sheet.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let lower = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6))
        let upper = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.35))
        for step in 0..<48 {
            if element.exists, element.isHittable { return }
            if step < 24 {
                lower.press(forDuration: 0.05, thenDragTo: upper)
            } else {
                upper.press(forDuration: 0.05, thenDragTo: lower)
            }
        }
    }

    private func retain(_ name: String, in app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
