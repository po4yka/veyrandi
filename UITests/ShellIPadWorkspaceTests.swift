import XCTest

/// Installed-app coverage for the iPad workspace of DESIGN.md section 11: the record panes, the readable column, and
/// the block columns. The ipad lane runs these on an iPad. The normal UI gate runs them on a phone, where the same
/// scenario asserts the one-column layout of a compact width. The keyboard commands have host tests only: a
/// synthesized key event marks the Simulator as having a hardware keyboard, which hides the software keyboard from
/// every later test on that Simulator.
@MainActor
final class ShellIPadWorkspaceTests: XCTestCase {
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private func launchExample(_ arguments: [String] = ShellLaunch.english) -> XCUIApplication {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        return launchShell(arguments + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
    }

    private func recordRows(in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", #"native\.transaction\.[0-9A-Fa-f-]{36}"#))
    }

    private func rotate(_ app: XCUIApplication, landscape: Bool) {
        XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
    }

    private func waitForSelected(_ element: XCUIElement, selected: Bool = true, _ message: String) {
        let predicate = NSPredicate(format: "isSelected == %@", NSNumber(value: selected))
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: shellTimeout), .completed, message)
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testRecordPanesOpenOnTheNewestRecordAndKeepTheChoiceAcrossWidthsAndHiddenAmounts() {
        let app = launchExample()
        selectShellRoot(.transactions, in: app)
        let rows = recordRows(in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        let detail = app.shellElement("native.transaction.detail")

        guard isPad else {
            XCTAssertFalse(detail.exists, "A compact width shows the list first.")
            rows.firstMatch.tap()
            XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "A compact width pushes the record.")
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
            return
        }

        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "The detail pane must open on the newest record.")
        XCTAssertTrue(rows.firstMatch.isHittable, "The list must stay beside the detail pane.")
        waitForSelected(rows.element(boundBy: 0), "The newest row must show that its record is open.")
        keep("Record panes · portrait · newest record")

        let second = app.buttons[rows.element(boundBy: 1).identifier]
        second.tap()
        waitForSelected(second, "Tapping a row must open its record in the pane.")
        waitForSelected(rows.element(boundBy: 0), selected: false, "One row shows as open.")

        selectShellRoot(.overview, in: app)
        shellContextItem(.overview, in: app).tap()
        selectShellRoot(.transactions, in: app)
        XCTAssertTrue(app.shellElement("native.transactions.pane.hidden").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(detail.exists, "Hidden mode must show no record, because the record page prints its amount.")
        keep("Record panes · hidden amounts")

        selectShellRoot(.overview, in: app)
        shellContextItem(.overview, in: app).tap()
        selectShellRoot(.transactions, in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        waitForSelected(second, "The record chosen before hiding returns when the amounts show.")

        rotate(app, landscape: true)
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        waitForSelected(second, "Rotation must keep the open record.")
        keep("Record panes · landscape · chosen record")
    }

    func testMovingTheOpenRecordToTrashOpensTheNextNewestRecord() {
        let app = launchExample()
        guard isPad else { return }
        selectShellRoot(.transactions, in: app)
        let rows = recordRows(in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        let newest = rows.element(boundBy: 0).identifier
        let trash = app.buttons["native.transaction.trash"]
        XCTAssertTrue(trash.waitForExistence(timeout: shellTimeout))
        for _ in 0..<8 where !trash.isHittable { app.shellElement("native.transaction.detail").swipeUp() }
        trash.tap()
        let confirm = app.buttons["native.records.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.buttons[newest].waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.transaction.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(
            app.staticTexts["This record is no longer available."].exists, "The pane must not keep a removed record.")
        waitForSelected(rows.element(boundBy: 0), "The pane must move to the row that is now the newest.")
    }

    func testPushedPagesKeepTheirReadableColumn() {
        let app = launchExample()
        rotate(app, landscape: true)
        let window = app.windows.firstMatch.frame

        selectShellRoot(.analytics, in: app)
        shellContextItem(.analytics, in: app).tap()
        let scope = app.shellElement("native.analysis.scope")
        XCTAssertTrue(scope.waitForExistence(timeout: shellTimeout))
        let askAI = scope.frame
        keep("Ask AI readable column")
        if isPad {
            XCTAssertLessThanOrEqual(askAI.width, 640, "The Ask AI page is a column of 640 pt.")
            XCTAssertGreaterThan(askAI.minX, 0.1 * window.width, "The Ask AI column must stay centred.")
        }

        selectShellRoot(.overview, in: app)
        let difference = app.buttons["summary.difference"]
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        difference.tap()
        XCTAssertTrue(app.shellElement("native.overview.cashFlow.report").waitForExistence(timeout: shellTimeout))
        let cashFlow = app.segmentedControls["native.overview.mode"]
        XCTAssertTrue(cashFlow.waitForExistence(timeout: shellTimeout))
        keep("Report readable column")
        if isPad {
            XCTAssertLessThanOrEqual(cashFlow.frame.width, 720, "A pushed page is a column of 720 pt.")
        }

        // A phone shows the list first; its record page is the same pushed page as above.
        if isPad {
            selectShellRoot(.transactions, in: app)
            let category = app.buttons["native.transaction.category"]
            XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
            XCTAssertLessThanOrEqual(category.frame.width, 600, "A record page is a column of 600 pt.")
        }
    }

    func testOverviewBlocksFlowInColumnsAndLargestTextKeepsOneColumn() {
        let app = launchExample()
        let accounts = app.shellElement("native.overview.block.accounts")
        XCTAssertTrue(accounts.waitForExistence(timeout: shellTimeout))
        let upcoming = app.shellElement("native.overview.block.upcomingPayments")
        for _ in 0..<6 where !upcoming.exists { app.swipeUp() }
        XCTAssertTrue(upcoming.waitForExistence(timeout: shellTimeout))
        // A card under the lower edge has its entrance scale of 0.94, so the row comes into view before the measure.
        revealNativeOverview(upcoming, in: app)
        keep("Overview block columns")
        if isPad {
            XCTAssertEqual(accounts.frame.minY, upcoming.frame.minY, accuracy: 1, "Blocks flow row by row.")
            XCTAssertGreaterThanOrEqual(accounts.frame.width, 380)
            XCTAssertGreaterThanOrEqual(upcoming.frame.minX, accounts.frame.maxX)
        } else {
            XCTAssertGreaterThanOrEqual(upcoming.frame.minY, accounts.frame.maxY, "A phone keeps one column.")
        }
        app.terminate()

        let large = launchExample(ShellLaunch.english + ShellLaunch.largestText)
        let largeAccounts = large.shellElement("native.overview.block.accounts")
        for _ in 0..<20 where !largeAccounts.exists { large.swipeUp() }
        XCTAssertTrue(largeAccounts.waitForExistence(timeout: shellTimeout))
        let largeUpcoming = large.shellElement("native.overview.block.upcomingPayments")
        for _ in 0..<20 where !largeUpcoming.exists { large.swipeUp() }
        XCTAssertTrue(largeUpcoming.exists)
        keep("Overview one column at the largest text size")
        XCTAssertGreaterThanOrEqual(
            largeUpcoming.frame.minY, largeAccounts.frame.maxY, "Accessibility sizes use one column.")
    }
}
