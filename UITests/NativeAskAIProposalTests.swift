import Foundation
import XCTest

/// Tag and account proposals over the controlled model, and the names that a cloud request sends.
extension NativeEntryTests {
    private func openAskAIPage(_ app: XCUIApplication) {
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
    }

    /// One record from the capture example and a "Trip" tag in the catalog.
    private func launchWithRecordAndTag(_ extra: [String] = ["-native-test-analysis", "ready"]) async
        -> XCUIApplication
    {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString] + extra)
        await createFirstAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        if app.buttons["native.capture.path.device"].waitForExistence(timeout: 2) {
            app.buttons["native.capture.path.device"].tap()
        }
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let save = app.buttons["native.capture.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        save.tap()
        XCTAssertTrue(app.shellElement("native.capture.saved").waitForExistence(timeout: shellTimeout))
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("catalog", in: app)
        await createCoreCatalogItem("Trip", button: "native.catalog.tag.new", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        closeShellSheet(in: app)
        return app
    }

    private func openFirstPreview(_ app: XCUIApplication) {
        let review = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.review.")
        ).firstMatch
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout))
        review.tap()
        XCTAssertTrue(app.buttons["native.analysis.preview.apply"].waitForExistence(timeout: shellTimeout))
    }

    func testATagProposalAppliesOnlyAfterApply() async {
        let app = await launchWithRecordAndTag()
        openAskAIPage(app)
        askNativeQuestion("Tag my trip records", in: app)
        openFirstPreview(app)
        let tags = app.shellElement("native.analysis.preview.row.r1.tags")
        XCTAssertTrue(tags.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(tags.label.contains("Trip"), tags.label)
        app.buttons["native.analysis.preview.apply"].tap()
        let result = app.shellElement("native.analysis.preview.row.r1.result")
        XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(result.label, "Saved")
        app.buttons["native.analysis.preview.done"].tap()
    }

    func testAnAccountMoveShowsBothBalanceChangesBeforeApply() async {
        let app = await launchWithRecordAndTag()
        // A second euro account to move the record to.
        let addAccount = app.buttons["native.accounts.add"]
        revealNativeOverview(addAccount, in: app)
        addAccount.tap()
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Wallet")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("20")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        app.buttons["native.setup.save"].tap()
        // The Overview is in the tree behind the setup sheet, so its existence does not show that the sheet closed.
        // A tab tap while the sheet closes is lost.
        XCTAssertTrue(
            app.buttons["native.setup.save"].waitForNonExistence(timeout: shellTimeout),
            "The account setup must close after Save.")
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))

        openAskAIPage(app)
        askNativeQuestion("Move this to my wallet", in: app)
        openFirstPreview(app)
        let account = app.shellElement("native.analysis.preview.row.r1.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("Wallet"), account.label)
        let effects = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.preview.row.r1.effect."))
        XCTAssertEqual(effects.count, 2, "A move must state the change of both balances.")
        let labels = effects.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains { $0.contains("Entry source balance") && $0.contains("+") }, "\(labels)")
        XCTAssertTrue(labels.contains { $0.contains("Wallet balance") && $0.contains("−") }, "\(labels)")
        attachScreen("Account move preview", app: app)
        app.buttons["native.analysis.preview.apply"].tap()
        let result = app.shellElement("native.analysis.preview.row.r1.result")
        XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(result.label, "Saved")
    }

    func testACloudRequestReviewListsTheTagAndAccountNamesItSends() async {
        let app = await launchWithRecordAndTag(["-native-test-ai", "ready"])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        app.buttons["native.ai.route.openai"].tap()
        let field = app.secureTextFields["native.ai.key.field"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("sk-test-key-1234")
        app.buttons["native.ai.key.save"].tap()
        XCTAssertTrue(app.shellElement("native.ai.key.stored").waitForExistence(timeout: shellTimeout))
        let use = app.buttons["native.ai.use"]
        for _ in 0..<4 where !use.isHittable { app.swipeUp() }
        use.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()

        openAskAIPage(app)
        askNativeQuestion("Tag my trip records", in: app)
        XCTAssertTrue(app.buttons["native.analysis.review.send"].waitForExistence(timeout: shellTimeout))
        let tags = app.shellElement("native.analysis.review.tags")
        for _ in 0..<4 where !tags.exists { app.swipeUp() }
        XCTAssertTrue(tags.exists)
        XCTAssertTrue(tags.label.contains("Trip"), tags.label)
        let accounts = app.shellElement("native.analysis.review.accounts")
        XCTAssertTrue(accounts.exists)
        XCTAssertTrue(accounts.label.contains("Entry source"), accounts.label)
        XCTAssertFalse(app.staticTexts["Notes, attachments, locations, tags and other spaces"].exists)
        attachScreen("Cloud review with tag and account names", app: app)
        app.buttons["native.analysis.review.cancel"].tap()
    }

    private func attachScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
