import Foundation
import XCTest

/// Analysis history: an export states its data first, and Delete moves a run to Trash, from where it returns.
extension NativeEntryTests {
    func testARunExportsWithItsDisclosureAndReturnsFromTrash() async {
        let app = launchShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-analysis", "ready"])
        await createFirstAccount(app)
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        askNativeQuestion("How much is left?", in: app)
        openAnalysisRuns(app)
        let runs = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run."))
        let run = runs.firstMatch
        XCTAssertTrue(run.waitForExistence(timeout: shellTimeout))
        for _ in 0..<4 where !run.isHittable { app.swipeUp() }
        run.tap()

        let export = app.buttons["native.analysis.history.export"]
        XCTAssertTrue(export.waitForExistence(timeout: shellTimeout))
        export.tap()
        XCTAssertTrue(app.staticTexts["The app you choose"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["No key and no unchecked text."].exists)
        XCTAssertTrue(app.buttons["native.analysis.export.share"].exists, "The export must offer the share action.")
        attachTrashScreen("Export disclosure", app: app)
        app.navigationBars.buttons["Cancel"].tap()

        app.buttons["native.analysis.history.delete"].tap()
        let confirm = app.buttons["native.analysis.history.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        let trash = app.buttons["native.analysis.history.trash"]
        XCTAssertTrue(trash.waitForExistence(timeout: shellTimeout), "Delete must return to Analysis runs.")
        XCTAssertFalse(runs.firstMatch.waitForExistence(timeout: 2), "A deleted run must leave the history.")

        for _ in 0..<4 where !trash.isHittable { app.swipeUp() }
        trash.tap()
        let trashed = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.trash.run.")
        ).firstMatch
        XCTAssertTrue(trashed.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(trashed.label.contains("Deleted for good after"), trashed.label)
        attachTrashScreen("AI history Trash", app: app)
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.trash.restore."))
            .firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Trash is empty"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(runs.firstMatch.waitForExistence(timeout: shellTimeout), "Restore must return the run.")
    }

    private func attachTrashScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
