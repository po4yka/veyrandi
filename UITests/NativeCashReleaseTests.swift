import XCTest

@MainActor
final class NativeCashReleaseTests: XCTestCase {
    func testFuturePeriodReleaseReducesMultiPeriodShortageWithoutMovingCash() async {
        let (app, args) = await createOwner()
        guard let firstID = await assignFirstPeriod(in: app) else { return }
        app.swipeUp()
        let second = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND identifier != %@", "native.budget.cash.assign.", firstID)
        ).firstMatch
        XCTAssertTrue(second.waitForExistence(timeout: shellTimeout)); guard second.exists else { return }
        let futurePeriodID = String(second.identifier.dropFirst("native.budget.cash.assign.".count))
        guard await assign(second, in: app) else { return }
        let back = app.navigationBars.buttons.firstMatch
        let backReady = await waitForNativeAction(back, in: app)
        XCTAssertTrue(backReady); guard backReady else { return }
        back.tap()
        XCTAssertTrue(app.buttons["native.budget.cash.new"].waitForExistence(timeout: shellTimeout))
        shellTabButton(.overview, in: app).tap()
        guard await addUnclassifiedExpense(in: app) else { return }
        shellTabButton(.planning, in: app).tap()
        let budget = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(budget.waitForExistence(timeout: shellTimeout)); guard budget.exists else { return }
        budget.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.detail").waitForExistence(timeout: shellTimeout))
        let release = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.release." + futurePeriodID + ".")
        ).firstMatch
        if !release.isHittable || !app.windows.firstMatch.frame.contains(release.frame) { app.swipeUp() }
        let releaseReady = await waitForNativeAction(release, in: app)
        XCTAssertTrue(releaseReady); guard releaseReady else { return }
        release.tap()
        let originalShortage = app.shellElement("native.budget.cash.use.shortage")
        XCTAssertTrue(originalShortage.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(originalShortage.label.contains("130.00"))
        let amount = app.textFields["native.budget.cash.use.amount"]
        let amountReady = await waitForNativeAction(amount, in: app)
        XCTAssertTrue(amountReady); guard amountReady else { return }
        XCTAssertLessThanOrEqual(amount.frame.maxY, app.buttons["native.budget.cash.use.confirm"].frame.minY)
        amount.tap()
        XCTAssertTrue(app.keyboards.keys["3"].waitForExistence(timeout: shellTimeout))
        amount.typeText("30")
        keepRender("Release reviewed amount", app: app)
        let inputDone = app.buttons["native.budget.cash.use.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap(); app.swipeUp()
        keepRender("Release retained period and scope", app: app)
        let confirm = app.buttons["native.budget.cash.use.confirm"]
        let ready = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(ready); guard ready else { return }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.use.saved").waitForExistence(timeout: shellTimeout))
        keepRender("Release accepted", app: app)
        app.buttons["native.budget.cash.use.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let shortage = app.shellElement("native.budget.cash.shortage")
        XCTAssertTrue(shortage.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(shortage.label.contains("100.00"))
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(retained.label.contains("70.00"))
    }
    private func keepRender(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways
        add(attachment)
    }
    private func addUnclassifiedExpense(in app: XCUIApplication) async -> Bool {
        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout)); guard add.exists else { return false }
        add.tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let accountPicker = app.shellElement("native.entry.account")
        XCTAssertTrue(accountPicker.waitForExistence(timeout: shellTimeout)); accountPicker.tap()
        app.buttons["Cash backing · EUR"].tap()
        let actual = app.textFields["native.entry.amount"]
        XCTAssertTrue(actual.waitForExistence(timeout: shellTimeout)); actual.tap(); actual.typeText("430")
        let expenseReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(expenseReady); guard expenseReady else { return false }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        return true
    }
    private func createOwner() async -> (XCUIApplication, [String]) {
        let args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Cash backing")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return (app, args) }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return (app, args) }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        let create = app.buttons["native.budget.cash.new"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout)); guard create.exists else { return (app, args) }
        create.tap()
        let name = app.textFields["native.budget.cash.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout)); name.tap(); name.typeText("Food envelope")
        app.shellElement("native.budget.cash.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.budget.cash.category").tap(); app.buttons["native.budget.cash.category.new"].tap()
        let category = app.textFields["native.budget.cash.categoryName"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout)); category.tap(); category.typeText("Groceries")
        let save = app.buttons["native.budget.cash.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return (app, args) }
        save.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        let detail = app.shellElement("native.budget.cash.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        let categoryValue = app.shellElement("native.budget.cash.categoryValue")
        XCTAssertTrue(categoryValue.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(categoryValue.label.contains("Groceries"))
        let pool = app.shellElement("native.budget.cash.pool")
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(pool.label.contains("500.00"))
        return (app, args)
    }
    private func assignFirstPeriod(in app: XCUIApplication) async -> String? {
        let button = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.assign."))
            .firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout)); guard button.exists else { return nil }
        let identity = button.identifier
        return await assign(button, in: app) ? identity : nil
    }
    private func assign(_ button: XCUIElement, in app: XCUIApplication) async -> Bool {
        let actionReady = await waitForNativeAction(button, in: app)
        XCTAssertTrue(actionReady); guard actionReady else { return false }
        button.tap()
        app.shellElement("native.budget.cash.assignment.source").tap()
        app.buttons["Unassigned pool"].firstMatch.tap()
        let amount = app.textFields["native.budget.cash.assignment.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap(); amount.typeText("100")
        let confirm = app.buttons["native.budget.cash.assignment.confirm"]
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return false }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.assignment.done"].tap()
        return true
    }
}
