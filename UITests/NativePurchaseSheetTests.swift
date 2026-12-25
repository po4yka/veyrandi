import XCTest

@MainActor
final class NativePurchaseSheetTests: XCTestCase {
    func testAddChallengeAndAddCommitmentStayOpen() async {
        let app = await purchases()
        let challenge = app.buttons["native.purchases.challenge.save"]
        tap(app.buttons["native.purchases.challenge.add"], in: app)
        stays(challenge)
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(challenge.waitForNonExistence(timeout: shellTimeout), "Cancel must close Add challenge.")
        tap(app.buttons["native.purchases.challenge.add"], in: app)
        let name = app.textFields["Name"]
        lifeType("Cafe week", into: name, in: app)
        app.buttons["Cancel"].firstMatch.tap()
        let keep = app.buttons["Keep editing"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: shellTimeout))
        keep.tap()
        XCTAssertEqual(name.value as? String, "Cafe week")
        app.buttons["Cancel"].firstMatch.tap()
        let discard = app.buttons["Discard changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(challenge.waitForNonExistence(timeout: shellTimeout))
        tap(app.buttons["native.purchases.commitment.add.cap"], in: app)
        stays(app.buttons["native.purchases.commitment.save"])
    }

    func testHiddenWaitPriceAndInstallmentChargesMaskOnBlur() {
        let app = launchPreparedShell(.entrySource, ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hidden = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout))
        setShellSwitch(hidden, to: "1")
        app.shellElement("shell.sheet.close").tap()
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        tap(app.buttons["native.purchases.wait.add"], in: app)
        let price = app.textFields["native.purchases.wait.price"]
        lifeType("74.35", into: price, in: app)
        XCTAssertTrue(waitForValue("74.35", of: price))
        app.textFields["native.purchases.wait.name"].tap()
        XCTAssertFalse((price.value as? String ?? "").contains("74"))
        price.tap()
        XCTAssertFalse((price.value as? String ?? "").contains("74"))
        app.buttons["native.purchases.wait.cancel"].tap()
        let discard = app.buttons["Discard changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(price.waitForNonExistence(timeout: shellTimeout))

        tap(app.buttons["native.purchases.check"], in: app)
        let parts = app.switches["Pay in parts"]
        revealInSheet(parts, in: app)
        setShellSwitch(parts, to: "1")
        let fees = app.textFields["native.purchases.check.fees"]
        let interest = app.textFields["native.purchases.check.interest"]
        revealInSheet(fees, in: app)
        fees.tap()
        fees.typeText("38.25")
        XCTAssertTrue(waitForValue("38.25", of: fees))
        revealInSheet(interest, in: app)
        interest.tap()
        interest.typeText("19.75")
        XCTAssertTrue(waitForValue("19.75", of: interest))
        XCTAssertFalse((fees.value as? String ?? "").contains("38"))
        revealInSheet(fees, in: app, upward: true)
        fees.tap()
        XCTAssertFalse((fees.value as? String ?? "").contains("38"))
        XCTAssertFalse((interest.value as? String ?? "").contains("19"))
    }

    func testDecisionsStackWhenALabelDoesNotFitTheRow() async {
        let app = await purchases()
        tap(app.buttons["native.purchases.check"], in: app)
        let name = app.textFields["native.purchases.check.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Bike")
        let price = app.textFields["native.purchases.check.price"]
        price.tap(); price.typeText("120")
        app.buttons["native.purchases.check.price.done"].tap()
        let wait = app.buttons["native.purchases.check.wait"]
        let skip = app.buttons["native.purchases.check.skip"]
        revealInSheet(skip, in: app)
        XCTAssertTrue(wait.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(wait.label.hasPrefix("Wait "), wait.label)
        retain("Purchase decisions in English", in: app)
        assertDecisionsStack(in: app)
    }

    func testCategoryBesideTheKeyboardDoneButtonOpensItsMenu() async {
        let app = await purchases(extra: ShellLaunch.largestText, attempts: 60)
        tap(app.buttons["native.purchases.check"], in: app)
        let price = app.textFields["native.purchases.check.price"]
        XCTAssertTrue(price.waitForExistence(timeout: shellTimeout))
        price.tap(); price.typeText("90")
        let done = app.buttons["native.purchases.check.price.done"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        let category = app.shellElement("native.purchases.check.category")
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        align(category, with: done, in: app)
        XCTAssertTrue(app.keyboards.firstMatch.exists, "The keyboard must stay open during the scroll.")
        let (row, button) = (category.frame, done.frame)
        XCTAssertTrue((button.minY...button.maxY).contains(row.midY), "\(row) must be level with Done, \(button).")
        XCTAssertLessThan(row.midX, button.minX, "The tap must be beside Done.")
        retain("Category beside Done", in: app)

        let groceries = app.buttons["Groceries"].firstMatch
        XCTAssertFalse(groceries.exists)
        category.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(groceries.waitForExistence(timeout: shellTimeout), "A tap beside Done must open the menu.")
        groceries.tap()
        XCTAssertEqual(price.value as? String, "90")
    }

    func testReviewStaysOpen() async {
        let app = await purchases()
        let patterns = app.buttons["native.purchases.patterns"]
        tap(patterns, in: app)
        let categories = app.buttons["native.purchases.patterns.categories"]
        tap(categories, in: app)
        let groceries = app.switches["Groceries"]
        revealFromMargin(groceries, in: app)
        XCTAssertTrue(waitForSettled([groceries]))
        let place = groceries.frame
        setShellSwitch(groceries, to: "1")
        XCTAssertTrue(waitForSettled([groceries]))
        XCTAssertEqual(groceries.frame, place, "A switch must not move its row.")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(groceries.waitForNonExistence(timeout: shellTimeout))
        let question = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "64.35")).firstMatch
        revealFromMargin(question, in: app)
        XCTAssertTrue(question.exists, "The patterns page must show the question of the category.")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(categories.waitForNonExistence(timeout: shellTimeout))
        tap(question, in: app)
        stays(app.buttons["Save"])
    }

    func testWalletConfirmStaysOpen() async {
        let app = await purchases(extra: ["-native-test-wallet-payment"])
        tap(app.buttons["Confirm"], in: app)
        stays(app.buttons["native.purchases.wallet.confirm"])
    }

    func testHiddenWalletReviewMasksTheMerchantAndAccount() {
        let app = launchPreparedShell(.entrySource, ShellLaunch.english + ["-native-test-wallet-payment"])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let amounts = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        setShellSwitch(amounts, to: "1")
        app.shellElement("shell.sheet.close").tap()
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let confirm = app.buttons["Confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["Synthetic Cafe"].exists)
        let concealed = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Amounts are hidden")).firstMatch
        XCTAssertTrue(concealed.exists, "The hidden payment must keep the place of its amount.")
        confirm.tap()
        let account = app.shellElement("native.purchases.wallet.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.navigationBars["Wallet payment"].exists)
        account.tap()
        XCTAssertTrue(app.buttons["Entry source · EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["Entry source"].exists)
    }

    func testFundingFromASkippedWaitCountsAsMoved() async {
        let app = await moveSkippedWaitToGoal(time: false)
        let moved = app.staticTexts["native.purchases.wait.moved"]
        XCTAssertTrue(moved.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(moved.label.contains("30"), moved.label)
        retain("Decide sheet after the funding", in: app)
    }

    func testMovedToGoalIsInLifeTime() async {
        let app = await moveSkippedWaitToGoal(time: true)
        let moved = app.staticTexts["native.purchases.wait.moved"]
        XCTAssertTrue(moved.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(moved.label, "1.5 hours", "30 euros at 20 an hour is 1.5 hours.")
        XCTAssertFalse(moved.label.contains("€") || moved.label.contains("euro"), moved.label)
        retain("Moved to goal, life time", in: app)
    }

    private func moveSkippedWaitToGoal(time: Bool) async -> XCUIApplication {
        let book = NativeTestBook(currency: "EUR").account("Goal backing", opening: "500").goal("Trip", target: "300")
        let app = launchPreparedShell(
            book, ShellLaunch.english + (time ? ["-native-test-pay-rate", "20", "EUR"] : []))
        if time {
            let unit = app.buttons["shell.unitSwitch.time"]
            XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
            unit.tap()
            XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        }
        selectShellRoot(.planning, in: app)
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
        return app
    }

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

    func testHiddenCommitmentRowsMaskTheirAmounts() async {
        let app = await purchases()
        tap(app.buttons["native.purchases.commitment.add.wait"], in: app)
        lifeType("200", into: app.textFields["native.purchases.commitment.amount"], in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        let wait = NSPredicate(format: "label BEGINSWITH %@", "Wait 14 days at")
        let cap = NSPredicate(format: "label BEGINSWITH %@", "Housing: at most")
        let shown = app.buttons.matching(wait).firstMatch
        revealFromMargin(shown, in: app)
        XCTAssertTrue(shown.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(shown.label.contains("200"), shown.label)
        tap(app.buttons["native.purchases.commitment.add"], in: app)
        lifeType("100", into: app.textFields["native.purchases.commitment.amount"], in: app)
        lifeChoose(
            app.shellElement("native.purchases.commitment.category"),
            option: NSPredicate(format: "label == %@", "Housing"), in: app)
        app.buttons["native.purchases.commitment.save"].tap()
        XCTAssertTrue(app.buttons.matching(cap).firstMatch.waitForExistence(timeout: shellTimeout))

        app.navigationBars.buttons["BackButton"].tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let amounts = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        setShellSwitch(amounts, to: "1")
        app.shellElement("shell.sheet.close").tap()
        tap(app.buttons["native.purchases.open"], in: app)
        XCTAssertFalse(app.buttons.matching(cap).firstMatch.exists, "The hidden limit keeps its category private.")
        let hiddenCap = NSPredicate(format: "label BEGINSWITH %@", "Category: at most")
        for predicate in [wait, hiddenCap] {
            let masked = app.buttons.matching(predicate).firstMatch
            revealFromMargin(masked, in: app)
            XCTAssertTrue(masked.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(masked.label.contains("••••"), masked.label)
        }
    }

    private func purchases(extra: [String] = [], attempts: Int = 24) async -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + extra)
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        selectShellRoot(.planning, in: app)
        tap(app.buttons["native.purchases.open"], in: app, attempts: attempts)
        XCTAssertTrue(app.buttons["native.purchases.check"].waitForExistence(timeout: shellTimeout))
        return app
    }

    private func align(_ element: XCUIElement, with target: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 {
            let distance = target.frame.midY - element.frame.midY
            guard abs(distance) > 8 else { return }
            let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.4))
            let end = start.withOffset(CGVector(dx: 0, dy: min(max(distance, -140), 140)))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
    }

    private func tap(_ element: XCUIElement, in app: XCUIApplication, attempts: Int = 24) {
        revealFromMargin(element, in: app, attempts: attempts)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), element.description)
        element.tap()
    }

    private func stays(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout), file: file, line: line)
        XCTAssertFalse(element.waitForNonExistence(timeout: 2), "The sheet closed itself.", file: file, line: line)
    }

    private func retain(_ name: String, in app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
