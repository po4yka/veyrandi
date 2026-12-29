import XCTest

@MainActor
final class NativeSetupTests: XCTestCase {
    func testFirstLaunchRequiresCurrencyAndAccountBeforeDashboard() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        guard await passSetupColor(in: app) else { return }
        let next = app.buttons["native.setup.continue"]
        XCTAssertFalse(next.isEnabled)
        XCTAssertEqual(app.staticTexts["native.setup.continue.reason"].label, "Choose a currency.")
        app.buttons["EUR"].firstMatch.tap()
        next.tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(next.isEnabled)
        XCTAssertEqual(app.staticTexts["native.setup.continue.reason"].label, "Choose a type.")
        app.buttons["native.setup.type.cash"].tap()
        XCTAssertEqual(account.value as? String, "Cash", "The type gives the first name.")
        guard focusTextField(account, in: app) else { return }
        for _ in 0..<4 { app.keyboards.keys["delete"].tap() }
        XCTAssertFalse(next.isEnabled)
        XCTAssertEqual(app.staticTexts["native.setup.continue.reason"].label, "Enter an account name.")
        nameSetupAccount("Wallet", in: app)
        revealSetup(next, in: app)
        next.doubleTap()
        let opening = app.textFields["native.setup.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").exists)
        guard focusTextField(opening, in: app) else { return }
        opening.typeText("-")
        XCTAssertFalse(app.buttons["native.setup.save"].isEnabled)
        XCTAssertEqual(
            app.staticTexts["native.setup.save.reason"].label, "Enter the balance.",
            "A double tap on Continue must not save the account.")
    }

    func testAChoiceLeavesThePageInPlace() async {
        await expectAChoiceLeavesThePageInPlace([])
    }

    func testAChoiceLeavesThePageInPlaceAtTheLargestTextSize() async {
        await expectAChoiceLeavesThePageInPlace(ShellLaunch.largestText)
    }

    private func expectAChoiceLeavesThePageInPlace(_ size: [String]) async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString] + size)
        guard await passSetupColor(in: app) else { return }
        let title = app.staticTexts["native.setup.title"]
        let next = app.buttons["native.setup.continue"]
        func choose(_ option: XCUIElement, removes note: String) {
            revealSetup(option, in: app)
            expectAChoiceMovesNothing(option, [title, option, next], removes: note, in: app)
        }
        choose(app.buttons["EUR"].firstMatch, removes: "Choose a currency.")
        revealSetup(next, in: app)
        next.tap()
        XCTAssertTrue(app.textFields["native.setup.account"].waitForExistence(timeout: shellTimeout))
        waitForSetupPage(in: app)
        choose(app.buttons["native.setup.type.cash"], removes: "Choose a type.")
    }

    func testTheListFindsACurrencyByItsName() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        guard await passSetupColor(in: app) else { return }
        app.buttons["native.setup.currency"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Swiss")
        let franc = app.buttons["CHF"].firstMatch
        XCTAssertTrue(waitForSettled([app.keyboards.firstMatch, franc]))
        franc.tap()
        let row = app.buttons["native.setup.currency"]
        XCTAssertTrue(search.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("CHF"))
        XCTAssertTrue(row.label.contains("Swiss Franc"))
        XCTAssertTrue(app.buttons["native.setup.continue"].isEnabled)
    }

    func testVoiceOverReturnsToTheCurrencyRowAfterTheList() async throws {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        guard await passSetupColor(in: app) else { return }
        app.buttons["native.setup.currency"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap(); search.typeText("Swiss")
        let franc = app.buttons["CHF"].firstMatch
        XCTAssertTrue(waitForSettled([app.keyboards.firstMatch, franc]))
        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        defer { try? voiceOver.disable() }
        func speech() -> String { (try? voiceOver.currentSpeech().utterance) ?? "" }
        XCTAssertEqual(pollUntil { !speech().isEmpty }, .completed, "VoiceOver must run before the first touch.")
        franc.tap()
        XCTAssertEqual(
            pollUntil { speech().contains("Swiss Franc") }, .completed, "The first touch must select: \(speech())")
        franc.doubleTap()
        XCTAssertTrue(search.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(
            pollUntil { speech().contains("All currencies") && speech().contains("Swiss Franc") }, .completed,
            "VoiceOver must return to the row that opened the list: \(speech())")
    }

    func testAFailedSaveKeepsTheEntriesAndASecondSaveMakesOneAccount() async {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-first-save-failure",
            ])
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        nameSetupAccount("Second try", in: app)
        guard await typeSetupOpening("40", in: app) else { return }
        let save = app.buttons["native.setup.save"]
        save.tap()
        let failure = app.staticTexts["Setup was not saved. Your entries remain available."]
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.textFields["native.setup.opening"].value as? String, "40")
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").exists)
        attachSetup("Failed first save", app: app)
        save.tap()
        finishSetup(in: app)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows.firstMatch.label.contains("Second try"))
        XCTAssertTrue(rows.firstMatch.label.contains("€40.00"))
    }

    private func attachSetup(_ name: String, app: XCUIApplication) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testAClosedAppKeepsTheAccountAndDoesNotAskAgain() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-life-offer"])
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        nameSetupAccount("Kept account", in: app)
        guard await typeSetupOpening("75", in: app) else { return }
        app.buttons["native.setup.save"].tap()
        let title = app.staticTexts["native.setup.title"]
        XCTAssertEqual(pollUntil { title.label == "Kept account is open" }, .completed)
        XCTAssertFalse(app.buttons["native.setup.back"].exists, "A saved account has no way back to its form.")
        restartShell(app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.scrollViews["native.setup.page"].exists)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")).firstMatch
        revealNativeOverview(row, in: app)
        XCTAssertTrue(row.label.contains("Kept account"))
        XCTAssertTrue(row.label.contains("€75.00"))
    }

    func testHiddenAmountsHideTheDigitsOfTheAccountName() async {
        let storeID = UUID().uuidString
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", storeID, "-dev.po4yka.veyrandi.privacy.amountsHidden." + storeID, "YES",
            ])
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        nameSetupAccount("Card 4417", in: app)
        guard await typeSetupOpening("75", in: app) else { return }
        app.buttons["native.setup.save"].tap()
        let title = app.staticTexts["native.setup.title"]
        XCTAssertEqual(pollUntil { title.label == "Card •••• is open" }, .completed, title.label)
        attachSetup("Opened account with hidden amounts", app: app)
        let next = app.buttons["native.setup.continue"]
        revealSetup(next, in: app)
        next.tap()
        let skip = app.buttons["native.setup.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: shellTimeout))
        skip.tap()
        XCTAssertEqual(pollUntil { title.label == "Your book is ready" }, .completed, title.label)
        waitForSetupPage(in: app)
        attachSetup("Ready book with hidden amounts", app: app)
        XCTAssertTrue(app.staticTexts["Card ••••"].exists)
        XCTAssertFalse(app.staticTexts["Card 4417"].exists)
    }

    func testTimeZoneChangeKeepsSetupAvailableWhileNotificationAuthorizationIsPending() async {
        let storeID = UUID().uuidString
        let previousZone = TimeZone.current.identifier == "Pacific/Honolulu" ? "Europe/Paris" : "Pacific/Honolulu"
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", storeID, "-native.notifications.device-zone." + storeID, previousZone,
                "-native-test-hold-notification-authorization",
            ])
        let pending = app.staticTexts["native.test.notificationReadPending"]
        XCTAssertTrue(pending.waitForExistence(timeout: shellTimeout))
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        XCTAssertTrue(pending.exists)
    }

    func testAcceptedOpeningSurvivesRelaunchAndOpensScopedDetail() async {
        let storeID = UUID().uuidString
        let app = launchShell(ShellLaunch.english + ["-native-test-store", storeID])
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        nameSetupAccount("Synthetic reserve", in: app)
        guard await typeSetupOpening("1000.00", in: app) else { return }
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.doubleTap()
        finishSetup(in: app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        let row = rows.firstMatch
        revealNativeOverview(row, in: app)
        XCTAssertEqual(rows.count, 1, "A double tap must make one account.")
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.label.contains("Synthetic reserve"))
        XCTAssertTrue(row.label.contains("€1,000.00"))
        restartShell(app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.scrollViews["native.setup.page"].exists)
        revealNativeOverview(row, in: app)
        XCTAssertTrue(row.label.contains("Synthetic reserve"))
        XCTAssertTrue(row.label.contains("€1,000.00"))
        row.tap()
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Account detail after accepted row tap"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Account detail after accepted row tap"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertTrue(app.shellElement("native.account.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.account.detail.opening").exists)
    }
}

extension XCTestCase {
    @MainActor
    fileprivate func expectAChoiceMovesNothing(
        _ option: XCUIElement, _ parts: [XCUIElement], removes note: String, in app: XCUIApplication
    ) {
        let next = app.buttons["native.setup.continue"]
        XCTAssertTrue(waitForSettled(parts))
        XCTAssertEqual(app.staticTexts["native.setup.continue.reason"].label, note)
        let places = parts.map(\.frame.minY)
        option.tap()
        XCTAssertTrue(next.wait(for: \.isEnabled, toEqual: true, timeout: shellTimeout))
        XCTAssertTrue(waitForSettled(parts))
        for (part, place) in zip(parts, places) {
            XCTAssertEqual(part.frame.minY, place, accuracy: 1.5, "\(note) \(part) must stay in place.")
        }
        XCTAssertFalse(app.staticTexts[note].exists, "VoiceOver must not read a note that does not show.")
    }
}

@MainActor
final class NativeAdditionalAccountTests: XCTestCase {
    func testAChoiceLeavesTheEndOfTheCurrencyListInPlace() async {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        let add = app.buttons["native.accounts.add"]
        revealNativeOverview(add, in: app)
        add.tap()
        let list = app.collectionViews["native.setup.currency"]
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout))
        let last = app.buttons["ZWR"].firstMatch
        repeatAction(30, while: !last.exists) { list.swipeUp(velocity: 8000) }
        list.swipeUp(velocity: 8000)
        let next = app.buttons["native.setup.continue"]
        expectAChoiceMovesNothing(last, [last, next], removes: "Choose a currency.", in: app)
    }

    func testSecondAccountIsCreatedAndRetainedWithoutReplacingTheFirst() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccountFixture(named: "Transfer source", balance: "100", in: app)
        let add = app.buttons["native.accounts.add"]
        revealNativeOverview(add, in: app)
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        guard add.exists else { return }
        add.tap()
        XCTAssertTrue(app.collectionViews["native.setup.currency"].waitForExistence(timeout: shellTimeout))
        await createAccountFixture(named: "Transfer destination", balance: "0", in: app)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 2)
        restartShell(app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 2)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains { $0.contains("Transfer source") && $0.contains("€100.00") })
        XCTAssertTrue(labels.contains { $0.contains("Transfer destination") && $0.contains("€0.00") })
    }
}

extension NativeBackupTests {
    func testARestoreFromTheFirstPageOpensTheBookWithNoSetupQuestion() async {
        let source = launchPreparedShell(.backupSource(), ShellLaunch.english)
        await createVerifiedLocalBackup(in: source)
        source.terminate()
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-life-offer"])
        guard await chooseSetupCurrency("USD", in: app) else { return }
        nameSetupAccount("Not saved", in: app)
        app.buttons["native.setup.back"].tap()
        XCTAssertTrue(app.buttons["native.setup.currency"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.setup.back"].tap()
        let restore = app.buttons["native.data.restore.open"]
        let restoreReady = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(restoreReady); guard restoreReady else { return }; restore.tap()
        guard await prepareOriginalRestore(in: app, name: "Restored book") else { return }
        let confirm = app.buttons["native.data.restore.confirm"]
        repeatAction(8, while: !confirm.isHittable) { app.swipeUp() }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }; confirm.tap()
        let open = app.buttons["native.data.restore.openAccepted"]
        XCTAssertTrue(open.waitForExistence(timeout: shellTimeout))
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady); guard openReady else { return }; open.tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.scrollViews["native.setup.page"].exists, "A restored book must ask no setup question.")
        revealNativeOverview(rows.firstMatch, in: app)
        XCTAssertEqual(rows.count, 1, "The restore must keep the accounts of the backup only.")
        XCTAssertTrue(rows.firstMatch.label.contains("Backup source"))
        restartShell(app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.scrollViews["native.setup.page"].exists)
    }
}
