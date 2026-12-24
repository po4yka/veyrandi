import Foundation
import XCTest

extension XCTestCase {
    @MainActor func askNativeQuestion(_ text: String, in app: XCUIApplication) {
        let composer =
            app.textFields["native.analysis.composer"].exists
            ? app.textFields["native.analysis.composer"] : app.textViews["native.analysis.composer"]
        XCTAssertTrue(composer.waitForExistence(timeout: shellTimeout))
        composer.tap()
        composer.typeText(text)
        XCTAssertTrue(waitForValue(text, of: composer))
        let send = app.buttons["native.analysis.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()
    }

    @MainActor func openAnalysisDetails(_ app: XCUIApplication) {
        let line = app.buttons["native.analysis.deviceOnly"]
        XCTAssertTrue(line.waitForExistence(timeout: shellTimeout), "The place of the analysis must be stated.")
        line.tap()
        XCTAssertTrue(app.buttons["native.analysis.route.done"].waitForExistence(timeout: shellTimeout))
    }

    @MainActor func openAnalysisRuns(_ app: XCUIApplication) {
        let link = app.buttons["native.analysis.runs"]
        for _ in 0..<6 {
            guard !link.exists || !link.isHittable else { break }
            app.swipeDown()
        }
        XCTAssertTrue(link.waitForExistence(timeout: shellTimeout))
        link.tap()
        XCTAssertTrue(app.navigationBars.element(boundBy: 0).waitForExistence(timeout: shellTimeout))
    }
}

extension NativeEntryTests {
    private func openAskAI(_ app: XCUIApplication) {
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
    }

    private func launchWithRecord() async -> XCUIApplication {
        let arguments = ShellLaunch.english + ["-native-test-analysis", "ready"]
        let app = launchPreparedShell(.entrySource.capturedExample, arguments)
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        return app
    }

    private func sentences(_ app: XCUIApplication) -> XCUIElementQuery {
        app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence."))
    }

    func testSuggestedQuestionAnswersWithProvenanceDetailsAndARunDetail() async {
        let app = await launchWithRecord()
        openAskAI(app)
        let suggestion = app.buttons["native.analysis.suggestion.0"]
        XCTAssertTrue(suggestion.waitForExistence(timeout: shellTimeout), "An empty conversation offers questions.")
        XCTAssertEqual(suggestion.label, "What did I spend in this period?")
        XCTAssertFalse(app.buttons["native.analysis.runs"].exists, "No run yet, so no runs link.")
        suggestion.tap()
        XCTAssertTrue(sentences(app).firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(suggestion.exists, "The questions leave once the conversation starts.")
        let footer = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.provenance.")
        ).firstMatch
        XCTAssertTrue(footer.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(footer.label.hasPrefix("Checked against "), footer.label)
        XCTAssertTrue(footer.label.hasSuffix("On this device"), footer.label)
        let details = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.details.")
        ).firstMatch
        XCTAssertTrue(details.exists, "The answer offers its Details.")

        openAnalysisRuns(app)
        XCTAssertTrue(app.navigationBars["Analysis runs"].waitForExistence(timeout: shellTimeout))
        let run = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run.")
        ).firstMatch
        XCTAssertTrue(run.waitForExistence(timeout: shellTimeout))
        run.tap()
        XCTAssertTrue(app.navigationBars["Analysis run"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Nothing left this device"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["No charge"].exists)
        XCTAssertTrue(app.staticTexts["Turn 1 of 1"].exists)
    }

    func testQuestionShowsACheckedAnswerEvidenceAndADurableHistory() async {
        let app = await launchWithRecord()
        openAskAI(app)
        askNativeQuestion("Why did I spend more?", in: app)
        let sentence = sentences(app).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(sentence.label.hasPrefix("The first value is "))
        XCTAssertFalse(sentence.label.contains("{"), "A token must never reach the screen.")

        let chip = app.buttons.matching(
            NSPredicate(format: "identifier CONTAINS %@", ".evidence.0")
        ).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: shellTimeout))
        chip.tap()
        let done = app.buttons["native.analysis.evidence.done"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        done.tap()

        askNativeQuestion("And last month?", in: app)
        let count = NSPredicate(format: "count == 2")
        await fulfillment(of: [expectation(for: count, evaluatedWith: sentences(app))], timeout: shellTimeout)
        openAnalysisRuns(app)
        let times = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.capturedAt."))
        await fulfillment(of: [expectation(for: count, evaluatedWith: times)], timeout: shellTimeout)
        XCTAssertNotEqual(times.element(boundBy: 0).label, times.element(boundBy: 1).label)

        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        openAskAI(app)
        openAnalysisRuns(app)
        let run = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run.")
        ).firstMatch
        XCTAssertTrue(run.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(run.label.contains("And last month?") || run.label.contains("Why did I spend more?"))
        for _ in 0..<6 {
            guard !run.isHittable else { break }
            app.swipeUp()
        }
        run.tap()
        XCTAssertTrue(app.shellElement("native.analysis.history.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(sentences(app).firstMatch.waitForExistence(timeout: shellTimeout))
    }

    func testAnAmountThatTheAppDidNotCheckIsRefused() async {
        let app = await launchWithRecord()
        openAskAI(app)
        askNativeQuestion("unchecked", in: app)
        let status = app.shellElement("native.analysis.status")
        XCTAssertTrue(status.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(status.label, "This answer held an amount that could not be checked, so it is hidden.")
        XCTAssertFalse(sentences(app).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["You spent 70.00."].exists)
    }

    func testAReviewedChangeAppliesOnlyAfterApply() async {
        let app = await launchWithRecord()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("catalog", in: app)
        await createCoreCatalogItem("Food", button: "native.catalog.category.new", in: app)
        app.navigationBars.buttons.firstMatch.tap()
        closeShellSheet(in: app)
        openAskAI(app)
        askNativeQuestion("Fix my categories", in: app)
        let review = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.review.")
        )
        .firstMatch
        XCTAssertTrue(waitForSettled([review]))
        for _ in 0..<4 {
            guard !review.isHittable else { break }
            app.swipeUp()
        }
        XCTAssertTrue(review.isHittable)
        review.tap()
        let apply = app.buttons["native.analysis.preview.apply"]
        XCTAssertTrue(apply.waitForExistence(timeout: shellTimeout))
        apply.tap()
        let result = app.shellElement("native.analysis.preview.row.r1.result")
        XCTAssertTrue(result.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(result.label, "Saved")
        app.buttons["native.analysis.preview.done"].tap()

        askNativeQuestion("And now?", in: app)
        XCTAssertTrue(app.shellElement("native.analysis.threadRestarted").waitForExistence(timeout: shellTimeout))
    }

    func testAnAnswerKeepsMoneyInTheLifeTimeUnit() async {
        let arguments = ShellLaunch.english + ["-native-test-analysis", "ready", "-native-test-pay-rate", "20", "EUR"]
        let app = launchPreparedShell(.entrySource.capturedExample, arguments)
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        openAskAI(app)
        askNativeQuestion("How much is left?", in: app)
        let sentence = sentences(app).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(sentence.label.contains("€") || sentence.label.contains("euro"), sentence.label)
        let lifeTime = NSPredicate(format: "label MATCHES %@", ".*[0-9] (minutes?|hours?|(work )?days?)\\b.*")
        XCTAssertFalse(lifeTime.evaluate(with: sentence), sentence.label)
    }

    func testHiddenModeMasksTheAmountOfAnAnswer() async {
        let app = await launchWithRecord()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        openAskAI(app)
        askNativeQuestion("How much is left?", in: app)
        let sentence = sentences(app).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(sentence.label.contains("Amounts are hidden"), sentence.label)
    }
}
