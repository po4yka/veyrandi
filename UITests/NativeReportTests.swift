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
        app.textFields["native.setup.opening"].tap(); app.textFields["native.setup.opening"].typeText("500")
        let setup = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setup, in: app)
        XCTAssertTrue(setupReady); setup.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellElement("shell.toolbar.add").tap()
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap(); app.buttons["Report source · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        let save = app.buttons["native.entry.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForNonExistence(timeout: shellTimeout))
        let difference = app.shellElement("native.report.difference")
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        guard difference.exists else { return }
        XCTAssertTrue(difference.label.contains("12.50"))
        let differenceReady = await waitForNativeAction(difference, in: app)
        XCTAssertTrue(differenceReady)
        difference.tap()
        let source = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.report.source."))
            .firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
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
        app.navigationBars.buttons.firstMatch.tap()
        app.shellElement("shell.toolbar.amounts").tap()
        XCTAssertFalse(difference.label.contains("12.50"))
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "Native accepted Difference hidden EN"; image.lifetime = .keepAlways; add(image)
    }
}
