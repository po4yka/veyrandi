import XCTest

@MainActor
final class NativeRetainedOwnerNameTests: XCTestCase {
    func testHiddenBudgetEditReplacementDiscardKeepsAcceptedNameAndCash() async { await exercise(.budget) }
    func testHiddenCashBudgetEditReplacementDiscardKeepsAcceptedNameAndCash() async { await exercise(.cashBudget) }
    func testHiddenGoalEditReplacementDiscardKeepsAcceptedNameAndCash() async { await exercise(.goal) }
    func testHiddenDebtEditReplacementDiscardKeepsAcceptedNameAndCash() async { await exercise(.debt) }

    private func exercise(_ owner: Owner) async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Owner backing", opening: "500"), store: store, ShellLaunch.english)
        shellTabButton(owner.root, in: app).tap()
        await create(owner, app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.buttons["shell.sheet.close"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", owner.prefix + ".row."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(row, in: app))
        row.tap()
        let edit = app.buttons[owner.prefix + ".edit"]
        let opener = owner == .debt ? app.buttons["native.debt.more"] : edit
        XCTAssertTrue(revealLazyRow(opener, in: app))
        opener.tap()
        if owner == .debt { XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout)); edit.tap() }
        let name = app.textFields[owner.prefix + ".name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((name.value as? String ?? "").contains("Saved EUR900 more"))
        name.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((name.value as? String ?? "").contains("Saved EUR900 more"))
        name.typeText("Replacement EUR20")
        XCTAssertEqual(name.value as? String, "Replacement EUR20")
        let done = app.buttons[owner.prefix + ".inputDone"]
        XCTAssertTrue(done.exists)
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse((name.value as? String ?? "").contains("Replacement"))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = owner.prefix + " hidden retained edit remasks replacement after keyboard Done"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        assertConcealedPreview(owner, in: app)
        app.buttons["Cancel"].firstMatch.tap()
        let discard = app.buttons["Discard changes"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        discard.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(opener.waitForExistence(timeout: shellTimeout))
        app.terminate()
        app.launchArguments = args
        app.launch()
        shellTabButton(owner.root, in: app).tap()
        XCTAssertTrue(revealLazyRow(row, in: app))
        XCTAssertTrue(row.label.contains("Saved EUR900 more"))
        XCTAssertFalse(row.label.contains("Replacement"))
        shellTabButton(.overview, in: app).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("€500.00"))
    }

    private func create(_ owner: Owner, _ app: XCUIApplication) async {
        chooseRootMoreItem(owner.prefix + ".new", in: app)
        let name = app.textFields[owner.prefix + ".name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Saved EUR900 more")
        if owner == .budget {
            await selectNativeBudgetEuro(after: name, raw: "Saved EUR900 more", in: app)
        } else {
            app.shellElement(owner.prefix + ".currency").tap()
            app.buttons["EUR"].firstMatch.tap()
        }
        switch owner {
        case .budget:
            let limit = app.textFields["native.budget.limit"]
            lifeReveal(limit, in: app, inSheet: true)
            limit.tap()
            XCTAssertTrue(waitForNativeKeyboard(in: app))
            limit.typeText("150")
        case .goal:
            app.textFields["native.goal.amount"].tap()
            app.textFields["native.goal.amount"].typeText("300")
        case .cashBudget:
            app.shellElement("native.budget.cash.category").tap()
            app.buttons["native.budget.cash.category.new"].tap()
            let category = app.textFields["native.budget.cash.categoryName"]
            category.tap()
            category.typeText("Groceries")
        case .debt:
            app.shellElement("native.debt.direction").tap()
            app.buttons["Money I owe"].tap()
            app.shellElement("native.debt.accrual").tap()
            app.buttons["Interest-free"].tap()
            app.textFields["native.debt.principal"].tap()
            app.textFields["native.debt.principal"].typeText("100")
        }
        if owner == .budget || owner == .goal {
            app.buttons[owner.prefix + ".inputDone"].tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
            let preview = app.shellElement(owner.prefix + ".preview")
            showCoreControl(preview, in: app, completeFrame: true)
            let summary = preview.label + (preview.value as? String ?? "")
            XCTAssertTrue(summary.contains(owner == .budget ? "150.00 euros" : "0%"), summary)
        }
        let save = app.buttons[owner.prefix + ".save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement(owner.prefix + ".saved").waitForExistence(timeout: shellTimeout))
        app.buttons[owner.prefix + ".done"].tap()
    }

    private func assertConcealedPreview(_ owner: Owner, in app: XCUIApplication) {
        guard owner == .budget || owner == .goal else { return }
        let neighbor = owner == .budget ? "native.budget.rollover" : "native.goal.hasDeadline"
        showCoreControl(app.shellElement(neighbor), in: app, completeFrame: true)
        XCTAssertFalse(app.shellElement(owner.prefix + ".preview").exists)
        let spoken = owner == .budget ? "150.00 euros" : "0%"
        XCTAssertFalse(
            app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", spoken)).firstMatch.exists
        )
    }

    private enum Owner: Equatable {
        case budget, cashBudget, goal, debt
        var prefix: String {
            switch self {
            case .budget: "native.budget"
            case .cashBudget: "native.budget.cash"
            case .goal: "native.goal"
            case .debt: "native.debt"
            }
        }
        var root: ShellRoot { self == .debt ? .capital : .planning }
    }
}
