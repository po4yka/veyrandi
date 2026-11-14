import XCTest

@MainActor
final class NativeTransactionFiltersTests: XCTestCase {
    func testAmountTokenSummaryDayGroupAndHiddenMode() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app)
        await addExpense("12.50", note: "Lunch note", in: app)
        await addExpense("20.00", note: "Taxi note", in: app)
        selectShellRoot(.transactions, in: app)

        let summary = app.shellElement("native.transactions.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout))
        let spoken = "\(summary.label) \(summary.value as? String ?? "")"
        XCTAssertTrue(spoken.contains("2 records"), spoken)
        let header = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.transactions.day.")
        ).firstMatch
        reveal(header, in: app)
        XCTAssertTrue(header.label.contains("Today"), header.label)
        XCTAssertTrue(header.label.contains("32.50"), header.label)

        // The minimum keeps one record, and its removable token brings the other record back.
        openFilters(in: app)
        let minimum = app.textFields["native.transactions.filter.minimum"]
        reveal(minimum, in: app)
        minimum.tap(); minimum.typeText("15")
        apply(in: app)
        let token = app.buttons["native.transactions.token.amount"]
        XCTAssertTrue(token.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(token.label.contains("15.00"), token.label)
        let filtered = "\(summary.label) \(summary.value as? String ?? "")"
        XCTAssertTrue(filtered.contains("1 records") || filtered.contains("1 record"), filtered)
        XCTAssertTrue(filtered.contains("20.00"), filtered)
        app.buttons["native.transactions.token.amount.remove"].tap()
        XCTAssertTrue(token.waitForNonExistence(timeout: shellTimeout))
        let restored = "\(summary.label) \(summary.value as? String ?? "")"
        XCTAssertTrue(restored.contains("2 records"), restored)

        // Hidden mode shows the count, no amount, no direction and no Amount filter.
        await setPrivacy(true, in: app)
        let hidden = "\(summary.label) \(summary.value as? String ?? "")"
        XCTAssertTrue(hidden.contains("2 records"), hidden)
        for text in ["32.50", "Expense", "Income", "Difference"] {
            XCTAssertFalse(hidden.contains(text), "Hidden summary must not show \(text): \(hidden)")
        }
        reveal(header, in: app)
        XCTAssertFalse(header.label.contains("32.50"), header.label)
        openFilters(in: app)
        XCTAssertFalse(app.textFields["native.transactions.filter.minimum"].waitForExistence(timeout: 2))
        app.buttons["Cancel"].tap()
        await setPrivacy(false, in: app)
        attach("Filters summary and day group", app)
    }

    func testRecentSearchesRunAgainAndHideAmountsWhileHidden() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app)
        await addExpense("12.50", note: "Lunch note", in: app)
        selectShellRoot(.transactions, in: app)
        submitSearch("Lunch", in: app)
        submitSearch("12.50", in: app)

        openEmptySearch(in: app)
        let recent = app.buttons.matching(identifier: "native.transactions.recent")
        XCTAssertTrue(recent.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(recent.count, 2)
        XCTAssertTrue(recent.element(boundBy: 0).label.contains("12.50"), recent.element(boundBy: 0).label)
        recent.element(boundBy: 1).tap()
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "Lunch")
        closeSearch(in: app)

        await setPrivacy(true, in: app)
        openEmptySearch(in: app)
        XCTAssertTrue(recent.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(recent.count, 1, "Hidden mode must not show an amount search.")
        XCTAssertTrue(recent.firstMatch.label.contains("Lunch"), recent.firstMatch.label)
        let clear = app.buttons["native.transactions.recent.clear"]
        XCTAssertTrue(clear.waitForExistence(timeout: shellTimeout))
        clear.tap()
        XCTAssertTrue(recent.firstMatch.waitForNonExistence(timeout: shellTimeout))
    }

    func testDraftsBlockResumesAndCalendarDayAndPlannedRowsFilter() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app)
        await addExpense("12.50", note: "Lunch note", in: app)
        // A draft shows above the records and resumes in the form.
        app.shellElement("shell.toolbar.add").tap()
        app.shellElement("native.entry.manual").tap()
        chooseAccount(in: app)
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("7.")
        app.shellElement("native.entry.cancel").tap()
        app.buttons["Save draft and close"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)
        let draft = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.entry.draft."))
            .firstMatch
        reveal(draft, in: app)
        draft.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "7.")
        app.shellElement("native.entry.cancel").tap()
        app.buttons["Save draft and close"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))

        // A calendar day becomes one removable Day token.
        chooseRootMoreItem("shell.more.calendar", in: app)
        let today = Calendar(identifier: .gregorian).component(.day, from: Date())
        let cell = app.buttons["native.calendar.day.\(today)"]
        XCTAssertTrue(cell.waitForExistence(timeout: shellTimeout))
        cell.tap()
        let show = app.buttons["native.calendar.showRecords"]
        reveal(show, in: app)
        show.tap()
        let day = app.buttons["native.transactions.token.day"]
        XCTAssertTrue(day.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(day.label.contains("Today"), day.label)
        XCTAssertFalse(draft.exists, "A filtered list has no Drafts block.")
        app.buttons["native.transactions.token.day.remove"].tap()
        XCTAssertTrue(day.waitForNonExistence(timeout: shellTimeout))

        // The Planned state lists an open payment, which opens its own page.
        shellTabButton(.planning, in: app).tap()
        let new = revealRootMoreItem("native.repeating.new", in: app)
        new.tap()
        let name = app.textFields["native.repeating.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Rent plan")
        let planAmount = app.textFields["native.repeating.amount"]
        planAmount.tap(); planAmount.typeText("100")
        app.buttons["native.repeating.save"].tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)
        openFilters(in: app)
        let state = app.buttons["native.transactions.filter.state"]
        reveal(state, in: app)
        state.tap()
        app.buttons["Planned"].tap()
        apply(in: app)
        let plan = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transactions.plan."))
            .firstMatch
        reveal(plan, in: app)
        XCTAssertTrue(plan.label.contains("Rent plan"), plan.label)
        let records = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertFalse(records.firstMatch.exists, "The Planned state lists no record.")
        plan.tap()
        XCTAssertTrue(app.buttons["native.occurrence.skip"].waitForExistence(timeout: shellTimeout))
        attach("Planned payment opened from Transactions", app)
        app.buttons["native.transactions.plan.done"].tap()
        XCTAssertTrue(app.buttons["native.transactions.token.state"].waitForExistence(timeout: shellTimeout))
    }

    private func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Filter source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    private func chooseAccount(in app: XCUIApplication) {
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); app.buttons["Filter source · EUR"].tap()
    }

    private func addExpense(_ value: String, note text: String, in app: XCUIApplication) async {
        app.shellElement("shell.toolbar.add").tap()
        app.shellElement("native.entry.manual").tap()
        chooseAccount(in: app)
        let field = app.textFields["native.entry.amount"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout)); field.tap(); field.typeText(value)
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout)); inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let note = app.textFields["native.entry.note"]
        showCoreControl(note, in: app, completeFrame: true)
        note.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        note.typeText(text); inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
    }

    private func openFilters(in app: XCUIApplication) {
        // Filters stays inline in the list while Search is active; otherwise it lives in More.
        let filters = app.buttons["native.transactions.filters"].firstMatch
        if filters.exists {
            reveal(filters, in: app, downward: true)
        } else {
            _ = revealRootMoreItem("native.transactions.filters", in: app)
        }
        filters.tap()
        XCTAssertTrue(app.buttons["native.transactions.applyFilters"].waitForExistence(timeout: shellTimeout))
    }

    private func apply(in app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.navigationBars.firstMatch.tap() }
        let apply = app.buttons["native.transactions.applyFilters"]
        XCTAssertTrue(apply.waitForExistence(timeout: shellTimeout))
        apply.tap()
        XCTAssertTrue(apply.waitForNonExistence(timeout: shellTimeout))
    }

    private func submitSearch(_ text: String, in app: XCUIApplication) {
        openEmptySearch(in: app)
        let field = app.searchFields.firstMatch
        field.typeText(text); field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        closeSearch(in: app)
    }

    private func openEmptySearch(in app: XCUIApplication) {
        let toolbar = app.shellElement("shell.toolbar.search")
        XCTAssertTrue(toolbar.waitForExistence(timeout: shellTimeout)); toolbar.tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
    }

    /// Closing search clears its text and leaves the recent searches.
    private func closeSearch(in app: XCUIApplication) {
        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", "close")).firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: shellTimeout)); close.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.search").waitForExistence(timeout: shellTimeout))
    }

    private func setPrivacy(_ hidden: Bool, in app: XCUIApplication) async {
        let avatar = app.buttons["shell.toolbar.avatar"]
        let ready = await waitForNativeAction(avatar, in: app)
        XCTAssertTrue(ready)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let control = app.switches["shell.settings.amounts"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        setShellSwitch(control, to: hidden ? "1" : "0")
        app.buttons["shell.sheet.close"].tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication, downward: Bool = false) {
        for _ in 0..<8 where !(element.exists && element.isHittable) {
            let list = app.collectionViews.firstMatch
            if downward { list.swipeDown() } else { list.swipeUp() }
        }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name; shot.lifetime = .keepAlways; add(shot)
    }
}
