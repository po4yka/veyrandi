import Foundation
import XCTest

extension NativeCapitalTests {
    func testAccountPageReconcilesLeavesTotalsAndArchives() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Everyday")
        let initial = app.textFields["native.setup.opening"]
        initial.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        initial.typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setupSave, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }; setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.capital).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        guard positionNativeRootControl(account, root: .capital, in: app, towardEndWhenAbsent: true) else { return }
        account.tap()

        let more = app.buttons["native.account.more"]
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout))
        more.tap(); app.buttons["Reconcile"].firstMatch.tap()
        let statement = app.textFields["native.account.reconcile.statement"]
        XCTAssertTrue(statement.waitForExistence(timeout: shellTimeout))
        statement.tap(); statement.typeText("480.5")
        let difference = app.staticTexts["native.account.reconcile.difference"]
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(difference.label.contains("19.50"), difference.label)
        app.buttons["native.account.reconcile.save"].tap()
        XCTAssertTrue(statement.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€480.50"].firstMatch.waitForExistence(timeout: shellTimeout))

        more.tap(); app.buttons["Reconcile"].firstMatch.tap()
        let history = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.account.reconciliation."))
        XCTAssertTrue(history.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(history.count, 1)
        statement.tap(); statement.typeText("480.50")
        let done = app.buttons["native.account.reconcile.save"]
        XCTAssertEqual(done.label, "Done")
        done.tap()
        XCTAssertTrue(statement.waitForNonExistence(timeout: shellTimeout))
        more.tap(); app.buttons["Reconcile"].firstMatch.tap()
        XCTAssertTrue(history.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(history.count, 2)
        app.buttons["Cancel"].firstMatch.tap()

        more.tap(); app.buttons["Include in totals"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Not in totals"].firstMatch.waitForExistence(timeout: shellTimeout))

        more.tap(); app.buttons["Archive"].firstMatch.tap()
        let confirm = app.buttons["native.account.archive.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout)); confirm.tap()
        XCTAssertTrue(app.buttons["native.account.addRecord"].waitForNonExistence(timeout: shellTimeout))
        more.tap()
        XCTAssertTrue(app.buttons["Restore"].firstMatch.waitForExistence(timeout: shellTimeout))
    }
}
