import XCTest

@MainActor
final class NativeEmptyMonthTests: XCTestCase {
    func testFirstRecordReplacesTheEmptyMonthOfANewBook() async {
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        let add = app.buttons["native.transactions.empty.add"]
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout), "An empty month must offer Add in place.")
        XCTAssertTrue(app.staticTexts["No records yet"].exists, "A new book must say that it has no record.")
        XCTAssertTrue(app.buttons["native.transactions.empty.import"].exists)
        XCTAssertFalse(app.buttons["native.transactions.empty.nearest"].exists, "A new book has no month to go to.")
        let line = app.shellElement("native.transactions.dayLine")
        XCTAssertEqual(line.value as? String, "0 days with records")
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let detail = app.shellElement("native.transaction.detail")
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(add.frame.midX, window.midX, accuracy: 2, "The empty month must fill the window.")
        XCTAssertGreaterThan(line.frame.width, min(window.width, 720) * 0.7, "The line must use the page width.")

        add.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap()
        amount.typeText("12.50")
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()

        XCTAssertTrue(add.waitForNonExistence(timeout: shellTimeout), "The first record must replace the empty month.")
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", #"native\.transaction\.[0-9A-Fa-f-]{36}"#)
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        let marked = app.buttons["native.transactions.dayLine"]
        XCTAssertTrue(marked.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(marked.value as? String, "1 day with records")
        XCTAssertEqual(
            detail.waitForExistence(timeout: isPad ? shellTimeout : 0), isPad,
            "The first record must open in the pane of an iPad and stay in the list of an iPhone.")
    }

    func testEmptyMonthStaysBetweenTheTitleEdgeAndTheWindowEdgeInPortrait() {
        assertEmptyMonthStaysBetweenTheTitleEdgeAndTheWindowEdge(landscape: false)
    }

    func testEmptyMonthStaysBetweenTheTitleEdgeAndTheWindowEdgeInLandscape() {
        assertEmptyMonthStaysBetweenTheTitleEdgeAndTheWindowEdge(landscape: true)
    }

    private func assertEmptyMonthStaysBetweenTheTitleEdgeAndTheWindowEdge(landscape: Bool) {
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        for language in [ShellLaunch.english, ShellLaunch.arabic] {
            let app = launchPreparedShell(.shellFixture, language)
            if isPad, landscape {
                XCUIDevice.shared.orientation = .landscapeLeft
                XCTAssertTrue(waitForShellWindow(in: app, landscape: true), "The native window must rotate.")
            }
            selectShellRoot(.transactions, in: app)
            assertEmptyMonthMargins(in: app)
            guard isPad else { continue }
            let sidebar = app.cells.matching(NSPredicate(format: "label IN %@", ShellRoot.capital.titles)).firstMatch
            let wasOpen = sidebar.exists && sidebar.isHittable
            app.shellSidebarToggle().tap()
            XCTAssertEqual(
                pollUntil { (sidebar.exists && sidebar.isHittable) != wasOpen }, .completed, "The sidebar must change.")
            assertEmptyMonthMargins(in: app)
        }
    }

    private func assertEmptyMonthMargins(in app: XCUIApplication) {
        let add = app.buttons["native.transactions.empty.add"]
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        assertPeriodStartsOnTitleEdge(.transactions, in: app)
        let titles = NSPredicate(format: "label IN %@", ShellRoot.transactions.titles)
        let title = app.navigationBars.staticTexts.matching(titles).firstMatch.frame
        let window = app.windows.firstMatch.frame
        let isArabic = app.launchArguments.contains(ShellLaunch.arabic[1])
        let margin: CGFloat = window.width >= 414 ? 20 : 16
        let middle = isArabic ? (window.minX + margin + title.maxX) / 2 : (title.minX + window.maxX - margin) / 2
        XCTAssertEqual(
            add.frame.midX, middle, accuracy: 2, "The page must have one margin at each side: title \(title).")
    }

    func testEmptyMonthOpensTheNearestMonthWithRecords() {
        let book = NativeTestBook(currency: "EUR").account("Cash", opening: "100")
            .expense("3.00", account: "Cash", daysAgo: 45)
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        let nearest = app.buttons["native.transactions.empty.nearest"]
        XCTAssertTrue(nearest.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(nearest.label.hasSuffix("1 record"), nearest.label)
        let empty = app.buttons["native.transactions.month"].value as? String ?? ""
        let month = nearest.label.components(separatedBy: " · ").first ?? ""
        let titles = app.navigationBars.matching(identifier: "Transactions")
        XCTAssertEqual(titles.count, 1, "The record panes below the empty month must have no title of their own.")
        let titleHeight = titles.firstMatch.frame.height
        nearest.tap()
        XCTAssertTrue(nearest.waitForNonExistence(timeout: shellTimeout))
        let selected = app.buttons["native.transactions.month"].value as? String ?? ""
        XCTAssertTrue(selected.hasPrefix(month.prefix(3)) && selected.hasSuffix(month.suffix(4)), selected)
        XCTAssertTrue(app.buttons["native.transactions.dayLine"].waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            titles.firstMatch.frame.height, titleHeight, accuracy: 16, "The large title must show with the records.")

        movePeriod("native.transactions.month", .current(label: "Current month"), expecting: empty, in: app)
        XCTAssertTrue(nearest.waitForExistence(timeout: shellTimeout), "The empty month must show its own page again.")
        XCTAssertEqual(titles.count, 1, "The record panes must not keep their title below the empty month.")
        XCTAssertFalse(app.shellElement("native.transaction.detail").exists, "An empty month has no record to show.")
        XCTAssertEqual(
            nearest.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 2, "The empty month must fill the window.")
    }

    func testEmptyMonthFillsTheWindowAfterAMonthWithRecords() {
        let book = NativeTestBook(currency: "EUR").account("Cash", opening: "100", openedDaysAgo: 45)
            .expense("3.00", account: "Cash", daysAgo: 0)
        let app = launchPreparedShell(book, ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let detail = app.shellElement("native.transaction.detail")
        let nearest = app.buttons["native.transactions.empty.nearest"]
        let title = app.navigationBars["Transactions"]
        let sidebarButtons = app.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSidebar"))
        var opened: (titleHeight: CGFloat, sidebarButtons: Int)?
        for visit in ["first", "second"] {
            XCTAssertTrue(app.buttons["native.transactions.dayLine"].waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(
                detail.waitForExistence(timeout: isPad ? shellTimeout : 0), isPad,
                "A month with records must have its record pane before the \(visit) empty month.")
            XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
            let before = opened ?? (title.frame.height, sidebarButtons.count)
            opened = before
            XCTAssertEqual(
                title.frame.height, before.titleHeight, accuracy: 2, "The large title must return with the records.")
            XCTAssertEqual(
                sidebarButtons.count, before.sidebarButtons, "The list must not get a sidebar button on its return.")
            guard movePeriod("native.transactions.month", .earlier(fromIndex: 0), in: app) else { return }
            XCTAssertTrue(detail.waitForNonExistence(timeout: shellTimeout), "An empty month has no record to show.")
            guard nearest.waitForExistence(timeout: shellTimeout) else {
                return XCTFail("The \(visit) empty month must show its own page.")
            }
            XCTAssertEqual(
                nearest.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 2,
                "The empty month must fill the window.")
            nearest.tap()
        }
    }
}
