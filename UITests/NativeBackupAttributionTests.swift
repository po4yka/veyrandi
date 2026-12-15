import XCTest

extension NativeBackupTests {
    func testHiddenLocalBooksAndExportScopesRemainDistinct() async {
        let app = launchPreparedShell(.backupSource("Secret 500 owed"), ShellLaunch.english)
        await createVerifiedLocalBackup(in: app, accountName: "Secret 500 owed")
        guard app.shellElement("native.data.export.verified").exists else { return }
        guard await restoreNamedCopy(in: app, name: "I owe 500 EUR outgoing") else { return }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        guard await openBookData(in: app) else { return }
        guard await restoreNamedCopy(in: app, name: "I am owed 500 EUR incoming") else { return }
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        guard await openLocalBookChoices(in: app) else { return }
        let transfer = app.buttons["native.books.transfer"]
        XCTAssertTrue(transfer.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(transfer.isHittable)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        guard await hideBookNames(in: app) else { return }
        guard await openBookData(in: app) else { return }
        let restore = app.buttons["native.data.restore.open"]
        showCoreControl(restore, in: app, searchUpward: true)
        restore.tap()
        let replace = app.switches["native.data.restore.replace"].firstMatch
        XCTAssertTrue(replace.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(replace.label, "Replace Local space 3")
        XCTAssertFalse(replace.isEnabled)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        await selectFirstHiddenBook(in: app)
    }

    private func hideBookNames(in app: XCUIApplication) async -> Bool {
        let hidden = app.shellElement("shell.settings.amounts")
        for _ in 0..<8 { guard !hidden.isHittable else { break }; app.swipeDown() }
        let hiddenReady = await waitForNativeAction(hidden, in: app)
        XCTAssertTrue(hiddenReady)
        guard hiddenReady else { return false }
        setShellSwitch(hidden, to: "1")
        return true
    }

    private func selectFirstHiddenBook(in app: XCUIApplication) async {
        guard await openLocalBookChoices(in: app) else { return }
        let books = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.localBook."))
        XCTAssertEqual(books.count, 3)
        XCTAssertFalse(app.shellElement("native.books.transfer").exists)
        XCTAssertFalse(app.buttons["Confirm transfer"].exists)
        XCTAssertFalse(app.shellElement("native.bookTransfer.swap").exists)
        let first = books.matching(NSPredicate(format: "label == %@", "Local space 1")).firstMatch
        let second = books.matching(NSPredicate(format: "label == %@", "Local space 2")).firstMatch
        let third = books.matching(NSPredicate(format: "label == %@", "Local space 3")).firstMatch
        XCTAssertTrue(first.exists && second.exists && third.exists)
        XCTAssertTrue(third.isSelected)
        XCTAssertFalse(third.isEnabled)
        guard first.exists && second.exists && third.exists else { return }
        let firstID = String(first.identifier.dropFirst("native.localBook.".count))
        let secondID = String(second.identifier.dropFirst("native.localBook.".count))
        keepHiddenBookScreen(in: app, name: "Hidden full registry book choices")
        let firstReady = await waitForNativeAction(first, in: app)
        XCTAssertTrue(firstReady)
        guard firstReady else { return }
        first.tap()
        XCTAssertEqual(app.staticTexts["native.localBooks.selection.name." + firstID].label, "Local space 1")
        let confirm = app.buttons["native.localBooks.confirm"]
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady)
        guard confirmReady else { return }
        confirm.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        guard await openLocalBookChoices(in: app) else { return }
        XCTAssertTrue(app.buttons["native.localBook." + firstID].isSelected)
        XCTAssertEqual(app.buttons["native.localBook." + secondID].label, "Local space 2")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        checkHiddenReplacement(in: app)
        guard await openBookData(in: app) else { return }
        await reviewOnlySecondBook(in: app, firstID: firstID, secondID: secondID)
    }

    private func checkHiddenReplacement(in app: XCUIApplication) {
        let deletion = app.buttons["native.data.delete.open"]
        showCoreControl(deletion, in: app, searchUpward: true)
        deletion.tap()
        let replacement = app.shellElement("native.data.delete.replacement")
        XCTAssertTrue(replacement.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Local space 1"].exists)
        replacement.tap()
        let last = app.buttons["Local space 3"].firstMatch
        XCTAssertTrue(last.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["Local space 2"].firstMatch.exists)
        last.tap()
        app.navigationBars.buttons["Cancel"].firstMatch.tap()
    }

    private func restoreNamedCopy(in app: XCUIApplication, name: String) async -> Bool {
        let restore = app.buttons["native.data.restore.open"]
        for _ in 0..<8 { guard !restore.isHittable else { break }; app.swipeDown() }
        let restoreReady = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(restoreReady)
        guard restoreReady else { return false }
        restore.tap()
        guard await prepareOriginalRestore(in: app, name: name) else { return false }
        let scope = app.shellElement("native.data.restore.scope")
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        let confirm = app.buttons["native.data.restore.confirm"]
        let window = app.windows.firstMatch
        revealInForm(confirm, in: window, attempts: 12) {
            window.frame.insetBy(dx: 0, dy: 44)
        }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady)
        guard confirmReady else { return false }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.restore.saved").waitForExistence(timeout: shellTimeout))
        let open = app.buttons["native.data.restore.openAccepted"]
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady)
        guard openReady else { return false }
        open.tap()
        return app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout)
    }

    private func openBookData(in app: XCUIApplication) async -> Bool {
        let data = app.buttons["native.settings.data"]
        showCoreControl(data, in: app, searchUpward: true)
        let ready = await waitForNativeAction(data, in: app)
        XCTAssertTrue(ready)
        if ready { data.tap() }
        return ready
    }

    private func openLocalBookChoices(in app: XCUIApplication) async -> Bool {
        let choices = app.buttons["native.settings.localBooks"]
        for _ in 0..<8 { guard !choices.isHittable else { break }; app.swipeUp() }
        let ready = await waitForNativeAction(choices, in: app)
        XCTAssertTrue(ready)
        if ready { choices.tap() }
        return ready
    }

    private func reviewOnlySecondBook(in app: XCUIApplication, firstID: String, secondID: String) async {
        let first = app.shellElement("native.data.export.book." + firstID)
        let second = app.shellElement("native.data.export.book." + secondID)
        XCTAssertTrue(first.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(second.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(first.label, "Local space 1")
        XCTAssertEqual(second.label, "Local space 2")
        setShellSwitch(second, to: "1")
        setShellSwitch(first, to: "0")
        XCTAssertEqual(second.label, "Local space 2")
        let entry = app.buttons["native.settings.import"]
        XCTAssertTrue(entry.label.contains("Import into Local space 1"), entry.label)
        XCTAssertTrue(entry.isHittable)
        entry.tap()
        let destination = app.staticTexts["native.import.destination"]
        XCTAssertTrue(destination.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(destination.label, "Import into Local space 1")
        keepHiddenBookScreen(in: app, name: "Hidden active import destination")
        app.buttons["native.import.close"].tap()
        XCTAssertTrue(destination.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(first.value as? String, "0")
        XCTAssertEqual(second.value as? String, "1")
        XCTAssertTrue(entry.label.contains("Import into Local space 1"))
        let backup = app.buttons["native.data.backup.new"]
        let ready = await waitForNativeAction(backup, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        backup.tap()
        let scope = app.staticTexts["native.data.export.scope." + secondID]
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(scope.label, "Local space 1")
        XCTAssertFalse(app.staticTexts["native.data.export.scope." + firstID].exists)
        keepHiddenBookScreen(in: app, name: "Hidden original selected file source order")
    }

    private func keepHiddenBookScreen(in app: XCUIApplication, name: String) {
        for secret in ["Secret 500 owed", "I owe 500 EUR outgoing", "I am owed 500 EUR incoming", "€500.00"] {
            XCTAssertFalse(app.staticTexts[secret].exists)
        }
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name; screen.lifetime = .keepAlways; add(screen)
    }
}
