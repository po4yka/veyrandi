import XCTest

@MainActor
final class NativeCashUseTests: XCTestCase {
    func testClassifiedActualConsumesReservedCashOnceAcrossRelaunch() async {
        let book = NativeTestBook(currency: "EUR").account("Cash backing", opening: "500")
            .cashBudget("Food envelope", category: "Groceries")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let args = app.launchArguments
        shellTabButton(.planning, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app)); row.tap()
        let detail = app.shellElement("native.budget.cash.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        let categoryValue = app.shellElement("native.budget.cash.categoryValue")
        XCTAssertTrue(categoryValue.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(categoryValue.label.contains("Groceries"))
        let pool = app.shellElement("native.budget.cash.pool")
        XCTAssertTrue(pool.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(pool.label.contains("500.00"))
        let assign = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.assign."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(assign, in: app))
        guard assign.exists else { return }
        assign.tap()
        app.shellElement("native.budget.cash.assignment.source").tap()
        app.buttons["Unassigned pool"].firstMatch.tap()
        let amount = app.textFields["native.budget.cash.assignment.amount"]
        lifeType("100", into: amount, in: app)
        let confirm = app.buttons["native.budget.cash.assignment.confirm"]
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.budget.cash.assignment.done"].tap()
        XCTAssertTrue(revealUpperRow(pool, in: app)); XCTAssertTrue(pool.label.contains("400.00"))
        guard await addClassifiedExpense(in: app) else { return }
        XCTAssertTrue(revealUpperRow(pool, in: app)); XCTAssertTrue(pool.label.contains("370.00"))
        let consume = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.consume.")
        ).firstMatch
        XCTAssertTrue(revealLazyRow(consume, in: app)); guard consume.exists else { return }
        consume.tap()
        app.shellElement("native.budget.cash.use.actual").tap()
        app.buttons["native.budget.cash.use.actual.first"].tap()
        let usedAmount = app.textFields["native.budget.cash.use.amount"]
        let amountReady = await waitForNativeAction(usedAmount, in: app)
        XCTAssertTrue(amountReady); guard amountReady else { return }
        XCTAssertLessThanOrEqual(usedAmount.frame.maxY, app.buttons["native.budget.cash.use.confirm"].frame.minY)
        usedAmount.tap()
        XCTAssertTrue(app.keyboards.keys["3"].waitForExistence(timeout: shellTimeout))
        usedAmount.typeText("30")
        keepRender("Consumption reviewed amount", app: app)
        let inputDone = app.buttons["native.budget.cash.use.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap(); app.swipeUp()
        keepRender("Consumption retained period and scope", app: app)
        let useConfirm = app.buttons["native.budget.cash.use.confirm"]
        let useReady = await waitForNativeAction(useConfirm, in: app)
        XCTAssertTrue(useReady); guard useReady else { return }
        useConfirm.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.use.saved").waitForExistence(timeout: shellTimeout))
        keepRender("Consumption accepted", app: app)
        app.buttons["native.budget.cash.use.done"].tap()
        XCTAssertTrue(revealUpperRow(pool, in: app)); XCTAssertTrue(pool.label.contains("400.00"))
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        XCTAssertTrue(revealLazyRow(row, in: app)); row.tap()
        let remaining = app.shellElement("native.budget.cash.period.remaining.0")
        XCTAssertTrue(revealLazyRow(remaining, in: app))
        XCTAssertTrue(remaining.label.contains("70.00"))
        XCTAssertTrue(revealUpperRow(pool, in: app)); XCTAssertTrue(pool.label.contains("400.00"))
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("470.00"))
    }

    private func keepRender(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways
        add(attachment)
    }
    private func addClassifiedExpense(in app: XCUIApplication) async -> Bool {
        let back = app.navigationBars.buttons.firstMatch
        let backReady = await waitForNativeAction(back, in: app)
        XCTAssertTrue(backReady); guard backReady else { return false }
        back.tap()
        XCTAssertTrue(rootMoreItemExists("native.budget.cash.new", root: .planning, in: app))
        shellTabButton(.overview, in: app).tap()
        let add = app.shellElement("shell.toolbar.add")
        let addReady = await waitForNativeAction(add, in: app)
        XCTAssertTrue(addReady); guard addReady else { return false }
        add.tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        let accountPicker = app.shellElement("native.entry.account")
        XCTAssertTrue(accountPicker.waitForExistence(timeout: shellTimeout)); accountPicker.tap()
        app.buttons["Cash backing · EUR"].tap()
        let categoryPicker = app.shellElement("native.entry.category")
        XCTAssertTrue(categoryPicker.waitForExistence(timeout: shellTimeout)); categoryPicker.tap()
        app.buttons.matching(
            NSPredicate(
                format: "label == %@ AND NOT (identifier BEGINSWITH %@)", "Groceries", "native.entry.categoryChip.")
        ).firstMatch.tap()
        let actualAmount = app.textFields["native.entry.amount"]
        XCTAssertTrue(actualAmount.waitForExistence(timeout: shellTimeout)); actualAmount.tap()
        actualAmount.typeText("30")
        let entryReady = await waitForNativeAction(app.buttons["native.entry.save"], in: app)
        XCTAssertTrue(entryReady); guard entryReady else { return false }
        app.buttons["native.entry.save"].tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        shellTabButton(.planning, in: app).tap()
        let owner = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.cash.row."))
            .firstMatch
        XCTAssertTrue(owner.waitForExistence(timeout: shellTimeout)); guard owner.exists else { return false }
        owner.tap()
        XCTAssertTrue(app.shellElement("native.budget.cash.detail").waitForExistence(timeout: shellTimeout))
        return true
    }

}
