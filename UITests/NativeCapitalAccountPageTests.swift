import Foundation
import XCTest

extension NativeCapitalTests {
    func testHiddenReconciliationCannotPostAnUnseenDifference() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday", opening: "500"), ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hide = app.shellElement("shell.settings.amounts")
        setShellSwitch(hide, to: "1")
        XCTAssertTrue(waitForShell(hide, property: "value", equals: "1"))
        app.buttons["shell.sheet.close"].tap()
        app.shellRootControl(.capital).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        guard positionNativeRootControl(account, root: .capital, in: app, towardEndWhenAbsent: true) else { return }
        account.tap()
        let more = app.buttons["native.account.more"]
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout))
        more.tap()
        app.buttons["Reconcile"].firstMatch.tap()
        XCTAssertTrue(app.shellElement("native.account.reconcile.hidden").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.textFields["native.account.reconcile.statement"].exists)
        XCTAssertFalse(app.buttons["native.account.reconcile.save"].exists)
        XCTAssertFalse(app.staticTexts["native.account.reconcile.difference"].exists)
    }

    func testAccountRowAndDetailShowStoredTime() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday", opening: "120"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        app.shellRootControl(.capital).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.account.", "6 hours stored")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        guard positionNativeRootControl(row, root: .capital, in: app, towardEndWhenAbsent: true) else { return }
        row.tap()
        let balance = app.shellElement("native.account.detail.balance")
        XCTAssertTrue(balance.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(balance.label.contains("6 hours stored"), balance.label)
    }

    func testAccountPageReconcilesLeavesTotalsAndArchives() async {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday", opening: "500"), ShellLaunch.english)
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
        let balance = app.shellElement("native.account.detail.balance")
        XCTAssertTrue(waitForShell(balance, property: "label", equals: "480.50 euros"), balance.label)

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
