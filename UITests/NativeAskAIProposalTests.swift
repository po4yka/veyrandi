import Foundation
import XCTest

extension NativeEntryTests {
    private func openAskAIPage(_ app: XCUIApplication) {
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
    }

    private func launchWithRecordAndTag(
        _ extra: [String] = ["-native-test-analysis", "ready"],
        book: NativeTestBook = .entrySource.capturedExample.tag("Trip")
    ) async -> XCUIApplication {
        let app = launchPreparedShell(book, ShellLaunch.english + extra)
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        return app
    }

    private func openFirstPreview(_ app: XCUIApplication) {
        let review = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.review.")
        ).firstMatch
        XCTAssertTrue(waitForSettled([review]))
        for _ in 0..<4 {
            guard !review.isHittable else { break }
            app.swipeUp()
        }
        XCTAssertTrue(review.isHittable)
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
        let app = await launchWithRecordAndTag(
            book: .entrySource.capturedExample.tag("Trip").account("Wallet", opening: "20"))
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
        let app = await launchWithRecordAndTag(
            ["-native-test-ai", "ready"], book: .entrySource.capturedExample.tag("Trip").category("Food"))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("aiAnalysis", in: app)
        app.buttons["native.ai.route.openai"].tap()
        let field = app.secureTextFields["native.ai.key.field"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap(); field.typeText("sk-test-key-1234")
        app.buttons["native.ai.key.save"].tap()
        XCTAssertTrue(app.shellElement("native.ai.key.stored").waitForExistence(timeout: shellTimeout))
        let use = app.buttons["native.ai.use"]
        for _ in 0..<4 {
            guard !use.isHittable else { break }
            app.swipeUp()
        }
        use.tap()
        XCTAssertTrue(app.shellElement("native.ai.inUse").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["shell.sheet.close"].firstMatch.tap()

        openAskAIPage(app)
        askNativeQuestion("Tag my trip records", in: app)
        XCTAssertTrue(app.buttons["native.analysis.review.send"].waitForExistence(timeout: shellTimeout))
        let tags = app.shellElement("native.analysis.review.tags")
        for _ in 0..<4 {
            guard !tags.exists else { break }
            app.swipeUp()
        }
        XCTAssertTrue(tags.exists)
        XCTAssertTrue(tags.label.contains("Trip"), tags.label)
        let accounts = app.shellElement("native.analysis.review.accounts")
        XCTAssertTrue(accounts.exists)
        XCTAssertTrue(accounts.label.contains("Entry source"), accounts.label)
        let categories = app.shellElement("native.analysis.review.categories")
        XCTAssertTrue(categories.exists)
        XCTAssertTrue(categories.label.contains("Food"), categories.label)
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
