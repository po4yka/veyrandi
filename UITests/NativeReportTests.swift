import XCTest

@MainActor
final class NativeReportTests: XCTestCase {
    func testDifferenceOpensAcceptedSourcesAndHiddenProjection() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Report source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setup = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setup, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); setup.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap(); app.buttons["Report source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        app.buttons["native.entry.inputDone"].tap()
        let save = app.buttons["native.entry.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        let difference = app.buttons["summary.difference"]
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        await assertAmount("12.50", on: difference)
        let differenceReady = await waitForNativeAction(difference, in: app)
        XCTAssertTrue(differenceReady)
        difference.tap()
        XCTAssertTrue(app.shellElement("native.overview.cashFlow.report").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        openSources(from: difference, in: app)
        let sources = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.overview.source."))
        let source = sources.firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(sources.count, 1)
        let sourceIdentity = source.identifier
        let sourceReady = await waitForNativeAction(source, in: app)
        XCTAssertTrue(sourceReady)
        let before = XCTAttachment(string: app.debugDescription)
        before.name = "Accepted report source before activation"; before.lifetime = .keepAlways; add(before)
        source.tap()
        let after = XCTAttachment(string: app.debugDescription)
        after.name = "Accepted report source after activation"; after.lifetime = .keepAlways; add(after)
        let visible = XCTAttachment(screenshot: app.screenshot())
        visible.name = "Accepted report source activation"; visible.lifetime = .keepAlways; add(visible)
        XCTAssertTrue(app.shellElement("native.transaction.detail").waitForExistence(timeout: shellTimeout))
        await correctAmount(in: app)
        await assertAmount("20.00", on: app.shellElement("native.transaction.summary"))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.overview.sources").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(sources.count, 1)
        XCTAssertEqual(sources.firstMatch.identifier, sourceIdentity)
        await assertAmount("20.00", on: app.buttons[sourceIdentity])
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        revealNativeOverview(difference, in: app)
        await assertAmount("20.00", on: difference)
        XCTAssertFalse(difference.label.contains("12.50"))
        difference.press(forDuration: 1)
        let hide = app.buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", "Hide amounts", "shell.toolbar.amounts")
        ).element
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout)); hide.tap()
        let hidden = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "NOT (label CONTAINS %@) AND NOT (label CONTAINS %@)", "20.00", "12.50"),
            object: difference)
        let hiddenResult = await XCTWaiter.fulfillment(of: [hidden], timeout: shellTimeout)
        XCTAssertEqual(hiddenResult, .completed)
        XCTAssertFalse(difference.label.contains("12.50"))
        XCTAssertFalse(difference.label.contains("20.00"))
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "Native accepted Difference hidden EN"; image.lifetime = .keepAlways; add(image)
        difference.press(forDuration: 1)
        let show = app.buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", "Show amounts", "shell.toolbar.amounts")
        ).element
        XCTAssertTrue(show.waitForExistence(timeout: shellTimeout)); show.tap()
        await assertAmount("20.00", on: difference)
        XCTAssertFalse(difference.label.contains("12.50"))
    }

    private func openSources(from difference: XCUIElement, in app: XCUIApplication) {
        difference.press(forDuration: 1)
        let list = app.buttons["Show as list"]
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout)); list.tap()
        XCTAssertTrue(app.navigationBars["Daily expense"].waitForExistence(timeout: shellTimeout))
        let day = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "12.50")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: shellTimeout)); day.tap()
        let records = app.buttons["native.overview.day.records"]
        XCTAssertTrue(records.waitForExistence(timeout: shellTimeout))
        revealNativeOverview(records, in: app); records.tap()
        XCTAssertTrue(app.shellElement("native.overview.sources").waitForExistence(timeout: shellTimeout))
    }

    private func correctAmount(in app: XCUIApplication) async {
        let edit = app.buttons["native.transaction.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout)); edit.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        amount.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); selectAll.tap()
        amount.typeText("20.00")
        XCTAssertEqual(amount.value as? String, "20.00")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout)); inputDone.tap()
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
    }

    private func assertAmount(_ amount: String, on element: XCUIElement) async {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", amount), object: element)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        XCTAssertEqual(result, .completed)
        XCTAssertTrue(element.label.contains(amount))
    }
}
