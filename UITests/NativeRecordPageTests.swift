import XCTest

@MainActor
final class NativeRecordPageTests: XCTestCase {
    var args: [String] = []

    override func setUp() async throws {
        args = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
    }

    func testLocationIsSetShownAndRemovedAcrossRelaunch() async {
        let app = launchShell(args)
        await createAccount(app)
        await createExpense("60", in: app)
        openFirstRecord(app)

        let row = app.buttons["native.transaction.location"]
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Add location"), row.label)
        row.tap()
        let name = app.textFields["native.record.location.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Location is not sent for analysis."].exists)
        name.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        name.typeText("Corner shop")
        app.buttons["native.record.location.done"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForLabel(of: row, containing: "Corner shop"), row.label)

        app.terminate()
        _ = launchShell(args)
        openFirstRecord(app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Corner shop"), row.label)

        row.tap()
        let remove = app.buttons["native.record.location.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: shellTimeout))
        remove.tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForLabel(of: row, containing: "Add location"), row.label)

        app.terminate()
        _ = launchShell(args)
        openFirstRecord(app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Add location"), row.label)
    }

    func testTagsRowSavesAndSurvivesRelaunch() async {
        let app = launchShell(args)
        await createAccount(app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("catalog", in: app)
        await createCoreCatalogItem("Work", button: "native.catalog.tag.new", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        closeShellSheet(in: app)
        await createExpense("60", in: app)
        openFirstRecord(app)

        let row = app.buttons["native.transaction.tags"]
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("None"), row.label)
        row.tap()
        let work = app.switches["native.record.tag.Work"]
        XCTAssertTrue(work.waitForExistence(timeout: shellTimeout))
        setShellSwitch(work, to: "1")
        app.buttons["native.record.tags.save"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForLabel(of: row, containing: "Work"), row.label)

        app.terminate()
        _ = launchShell(args)
        openFirstRecord(app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Work"), row.label)
    }

    private func waitForLabel(of element: XCUIElement, containing text: String) -> Bool {
        let found = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: found, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: shellTimeout) == .completed
    }

    func testSplitInPlaceCategoryAndUndoSurviveRelaunch() async {
        let app = launchShell(args)
        await createAccount(app)
        await createCategory("Food", in: app)
        await createCategory("Home", in: app)
        await createExpense("60", in: app)
        openFirstRecord(app)

        let category = app.buttons["native.transaction.category"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        category.tap()
        let food = app.buttons["native.record.category.Food"]
        XCTAssertTrue(food.waitForExistence(timeout: shellTimeout))
        food.tap()
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(category.label.contains("Food"), category.label)

        openMore(app, action: "native.transaction.split.open")
        let first = app.textFields["native.record.split.amount.0"]
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        first.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        first.typeText("35")
        XCTAssertTrue(app.staticTexts["€25.00 left"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.record.split.remainder.1"].tap()
        XCTAssertEqual(app.textFields["native.record.split.amount.1"].value as? String, "25")
        XCTAssertTrue(app.staticTexts["Fully split"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.record.split.confirm"].tap()
        XCTAssertTrue(app.staticTexts["Parts"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€35.00"].exists)
        XCTAssertTrue(app.staticTexts["€25.00"].exists)
        XCTAssertFalse(app.buttons["native.transaction.edit"].exists)

        app.terminate()
        _ = launchShell(args)
        openFirstRecord(app)
        XCTAssertTrue(app.staticTexts["Parts"].waitForExistence(timeout: shellTimeout))
        openMore(app, action: "native.transaction.split.undo")
        let undo = app.buttons["native.record.split.undoConfirm"]
        XCTAssertTrue(undo.waitForExistence(timeout: shellTimeout))
        undo.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["Parts"].exists)
        XCTAssertTrue(app.buttons["native.transaction.category"].label.contains("Food"))
        app.terminate()
        _ = launchShell(args)
        openFirstRecord(app)
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
    }

    func testPartNoteShowsAndHiddenAmountsKeepSplitAndRefund() async {
        let app = launchShell(args)
        await createAccount(app)
        await createExpense("60", in: app)
        openFirstRecord(app)

        openMore(app, action: "native.transaction.split.open")
        let first = app.textFields["native.record.split.amount.0"]
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        first.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        first.typeText("35")
        let note = app.textFields["native.record.split.note.0"]
        XCTAssertTrue(note.waitForExistence(timeout: shellTimeout))
        note.tap(); note.typeText("Groceries")
        app.buttons["native.record.split.remainder.1"].tap()
        app.buttons["native.record.split.confirm"].tap()
        XCTAssertTrue(app.staticTexts["Parts"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Groceries"].exists)
        openMore(app, action: "native.transaction.split.undo")
        app.buttons["native.record.split.undoConfirm"].tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()

        await setPrivacy(true, in: app)
        openFirstRecord(app)
        openMore(app, action: "native.transaction.refund")
        let refund = app.textFields["native.record.linked.amount"]
        XCTAssertTrue(refund.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((refund.value as? String ?? "").contains("60"), String(describing: refund.value))
        app.navigationBars.buttons["Cancel"].tap()

        openMore(app, action: "native.transaction.split.open")
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.textFields["native.record.split.note.0"].exists)
        first.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        first.typeText("35")
        XCTAssertEqual(first.value as? String, "35")
        XCTAssertFalse(app.staticTexts["€25.00 left"].exists)
        app.buttons["native.record.split.remainder.1"].tap()
        XCTAssertFalse((app.textFields["native.record.split.amount.1"].value as? String ?? "").contains("25"))
        XCTAssertTrue(app.staticTexts["Fully split"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.record.split.confirm"].tap()
        XCTAssertTrue(app.buttons["native.transaction.more"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.transaction.edit"].exists)
        XCTAssertFalse(app.staticTexts["€35.00"].exists)
        app.navigationBars.buttons.firstMatch.tap()
        await setPrivacy(false, in: app)
    }

    func testRefundListsNetAndTrashMovesItWithThePurchase() async {
        let app = launchShell(args)
        await createAccount(app)
        await createExpense("60", in: app)
        openFirstRecord(app)

        openMore(app, action: "native.transaction.refund")
        let amount = app.textFields["native.record.linked.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(amount.value as? String, "60")
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.press(forDuration: 1.1)
        if app.menuItems["Select All"].waitForExistence(timeout: 2) { app.menuItems["Select All"].tap() }
        amount.typeText("20")
        app.buttons["native.record.linked.save"].tap()
        let net = app.shellElement("native.transaction.refundNet")
        XCTAssertTrue(net.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(net.label.contains("€40.00"), net.label)

        app.terminate()
        _ = launchShell(args)
        app.shellRootControl(.transactions).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 2)
        rows.element(boundBy: 1).tap()
        if !app.shellElement("native.transaction.refundNet").waitForExistence(timeout: 2) {
            app.buttons["native.transaction.purchase"].tap()
        }
        XCTAssertTrue(app.shellElement("native.transaction.refundNet").waitForExistence(timeout: shellTimeout))
        let trash = app.buttons["native.transaction.trash"]
        scrollTo(trash, in: app)
        trash.tap()
        let confirm = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        let reviewed = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.records.review."))
        XCTAssertEqual(reviewed.count, 2)
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.transactions.results").waitForExistence(timeout: shellTimeout))
        let empty = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]+"))
        XCTAssertTrue(empty.firstMatch.waitForNonExistence(timeout: shellTimeout))
    }

    func testRowMenuSelectsAndBatchEditWritesEveryRecordOnce() async {
        let app = launchShell(args)
        await createAccount(app)
        await createCategory("Food", in: app)
        await createExpense("10", in: app)
        await createExpense("20", in: app)
        app.shellRootControl(.transactions).tap()
        let rows = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]+"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(rows.count, 2)

        let identities = [rows.element(boundBy: 0).identifier, rows.element(boundBy: 1).identifier]

        rows.element(boundBy: 0).swipeLeft()
        XCTAssertTrue(app.buttons["Move to Trash"].waitForExistence(timeout: shellTimeout))
        rows.element(boundBy: 0).swipeRight()
        XCTAssertTrue(app.buttons["Move to Trash"].waitForNonExistence(timeout: shellTimeout))
        rows.element(boundBy: 0).press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["native.transaction.row.edit"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.transaction.row.duplicate"].exists)
        XCTAssertTrue(app.buttons["native.transaction.row.trash"].exists)
        app.buttons["native.transaction.row.select"].tap()

        let selected = app.descendants(matching: .any)[identities[0]]
        XCTAssertTrue(selected.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(selected.value as? String, "Selected")
        let second = app.descendants(matching: .any)[identities[1]]
        XCTAssertTrue(second.waitForExistence(timeout: shellTimeout))
        for _ in 0..<4 where second.frame.maxY >= app.tabBars.firstMatch.frame.minY { app.swipeUp() }
        second.tap()
        XCTAssertEqual(second.value as? String, "Selected")
        let edit = app.buttons["native.transactions.editSelection"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        edit.tap()
        app.buttons["native.record.batch.category"].tap()
        app.buttons["native.record.batch.category.Food"].tap()
        let apply = app.buttons["native.record.batch.apply"]
        XCTAssertTrue(apply.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["2 will change"].exists)
        apply.tap()
        XCTAssertTrue(rootMoreItemExists("native.transactions.select", root: .transactions, in: app))
        XCTAssertFalse(app.buttons["native.transactions.editSelection"].exists)

        app.terminate()
        _ = launchShell(args)
        app.shellRootControl(.transactions).tap()
        for index in 0..<2 {
            let row = rows.element(boundBy: index)
            XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
            row.tap()
            let category = app.buttons["native.transaction.category"]
            XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(category.label.contains("Food"), category.label)
            app.navigationBars["Record"].buttons.firstMatch.tap()
        }
    }

    func openFirstRecord(_ app: XCUIApplication) {
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]+")
        )
        .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
    }

    func openMore(_ app: XCUIApplication, action: String) {
        let more = app.buttons["native.transaction.more"]
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout))
        more.tap()
        let button = app.buttons[action]
        XCTAssertTrue(button.waitForExistence(timeout: shellTimeout))
        button.tap()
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

    func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        var attempts = 0
        while !element.isHittable, attempts < 6 {
            app.swipeUp()
            attempts += 1
        }
    }

    func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.buttons["EUR"].firstMatch.waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.buttons["native.setup.continue"].tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Record source")
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
    }

    func createSecondAccount(_ name: String, in app: XCUIApplication) async {
        let create = app.buttons["native.accounts.add"]
        revealNativeOverview(create, in: app)
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let field = app.textFields["native.setup.account"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText(name)
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("100")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
    }

    func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func createCategory(_ name: String, in app: XCUIApplication) async {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("catalog", in: app)
        await createCoreCatalogItem(name, button: "native.catalog.category.new", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        closeShellSheet(in: app)
    }

    func createExpense(
        _ value: String, in app: XCUIApplication, currency: String? = nil, rate: String? = nil
    ) async {
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.buttons["native.entry.manual"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.manual"].tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Record source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText(value)
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        if let currency, let rate {
            app.shellElement("native.entry.currency").tap()
            let choice = app.shellElement("native.entry.currency.\(currency)")
            XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout))
            choice.tap()
            app.shellElement("native.entry.rateLevel").tap()
            let field = app.textFields["native.entry.rate"]
            XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
            field.tap(); field.typeText(rate)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(app.shellElement("native.entry.accountAmount").waitForExistence(timeout: shellTimeout))
        }
        let save = app.shellElement("native.entry.save")
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        let done = app.buttons["native.entry.done"]
        if !done.waitForExistence(timeout: shellTimeout) { attach(app, "Entry after Save") }
        XCTAssertTrue(done.exists)
        done.tap()
    }
}

extension NativeRecordPageTests {
    func testOneRefundCreditsTwoPurchases() async {
        let app = launchShell(args)
        await createAccount(app)
        await createExpense("30", in: app)
        await createExpense("60", in: app)
        openFirstRecord(app)
        openMore(app, action: "native.transaction.refund")
        let amount = app.textFields["native.record.linked.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        let original = amount.value as? String
        let add = app.buttons["native.record.refund.addPurchase"]
        scrollTo(add, in: app)
        add.tap()
        let choice = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.record.refund.choice.")
        ).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout))
        choice.tap()
        let share = app.textFields.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.record.refund.coverage.")
        ).firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: shellTimeout))
        share.tap()
        share.typeText("20")
        app.buttons["native.record.linked.save"].tap()
        let net = app.shellElement("native.transaction.refundNet")
        XCTAssertTrue(net.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(net.label.contains("€20.00"), "\(original ?? "") · \(net.label)")
    }
}
