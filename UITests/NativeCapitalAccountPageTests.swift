import Foundation
import XCTest

extension NativeCapitalTests {
    func testAccountRowAndDetailShowStoredTime() {
        let app = launchPreparedShell(
            NativeTestBook(currency: "EUR").account("Everyday", opening: "120"),
            ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.shellElement("shell.unitSwitch")
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5)).tap()
        XCTAssertTrue(waitForShell(unit, property: "value", equals: "Time"))
        app.shellRootControl(.capital).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "native.account.", "6 hours stored")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        guard positionNativeRootControl(row, root: .capital, in: app, towardEndWhenAbsent: true) else { return }
        row.tap()
        let detail = app.shellElement("native.account.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            detail.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "6 hours stored"))
                .firstMatch.waitForExistence(timeout: shellTimeout))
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
