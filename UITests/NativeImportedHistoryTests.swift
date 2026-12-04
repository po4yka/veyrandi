import XCTest

@MainActor
final class NativeImportedHistoryTests: XCTestCase {
    private static let statement = NativeTestBook.History(
        source: "statement", label: "Card statement 2025", quote: "COFFEE HOUSE 40.00 EUR",
        inferred: ["category", "date"])

    private static let book = NativeTestBook(currency: "EUR").account("History card", opening: "500")
        .category("Food").category("Home")

    func testRecordDetailShowsTheImportOrigin() {
        let app = launchPreparedShell(
            Self.book.history("40", category: "Food", source: Self.statement), store: UUID().uuidString,
            ShellLaunch.english)
        openFirstRecord(app)

        let origin = app.shellElement("native.transaction.origin")
        XCTAssertTrue(origin.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(origin.label.contains("History agent"), origin.label)
        let source = app.shellElement("native.transaction.origin.source")
        XCTAssertTrue(source.label.contains("Bank statement"), source.label)
        XCTAssertTrue(source.label.contains("Card statement 2025"), source.label)
        let quote = app.shellElement("native.transaction.origin.quote")
        XCTAssertTrue(quote.label.contains("COFFEE HOUSE 40.00 EUR"), quote.label)
        let inferred = app.shellElement("native.transaction.origin.inferred")
        XCTAssertTrue(inferred.label.contains("Category"), inferred.label)
        XCTAssertTrue(inferred.label.contains("Date"), inferred.label)
        keepScreenshot("Imported record detail", of: app)

        app.navigationBars.buttons.element(boundBy: 0).tap()
        openShellMoreMenu(root: .transactions, in: app).tap()
        openFirstRecord(app)
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(quote.exists, "Hidden mode hides the source text, which can hold the amount.")
    }

    func testChangingAnInferredCategoryKeepsTheOrigin() {
        let history = NativeTestBook.History(
            source: "message", label: "Bank messages", quote: nil, inferred: ["category"])
        let app = launchPreparedShell(
            Self.book.history("40", category: "Food", source: history), store: UUID().uuidString,
            ShellLaunch.english)
        openFirstRecord(app)

        let inferred = app.shellElement("native.transaction.origin.inferred")
        XCTAssertTrue(inferred.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(inferred.label.contains("Category"), inferred.label)
        let category = app.buttons["native.transaction.category"]
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        category.tap()
        let home = app.buttons["native.record.category.Home"]
        XCTAssertTrue(home.waitForExistence(timeout: shellTimeout))
        home.tap()
        XCTAssertTrue(category.waitForExistence(timeout: shellTimeout))
        expectation(for: NSPredicate(format: "label CONTAINS %@", "Home"), evaluatedWith: category)
        waitForExpectations(timeout: shellTimeout)

        XCTAssertTrue(inferred.waitForNonExistence(timeout: shellTimeout), "A changed category is not inferred.")
        XCTAssertTrue(app.shellElement("native.transaction.origin").exists, "The record keeps its origin.")
        let source = app.shellElement("native.transaction.origin.source")
        XCTAssertTrue(source.label.contains("Bank message"), source.label)
    }

    func testFirstMonthMarksTheImportedHistory() {
        let app = launchPreparedShell(
            Self.book.expense("25").history("40", category: "Food", source: Self.statement),
            store: UUID().uuidString, ShellLaunch.russian)
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.shellElement("native.analytics.expense").waitForExistence(timeout: shellTimeout))
        setHistory("1", in: app)
        XCTAssertTrue(waitForExpense(containing: "65", in: app))

        let with = app.shellElement("native.analytics.withImportedHistory")
        XCTAssertTrue(with.waitForExistence(timeout: shellTimeout), "Analytics state that they count history.")
        XCTAssertEqual(with.label, "С импортированной историей")
        XCTAssertFalse(app.shellElement("native.analytics.withoutImportedHistory").exists)
        keepScreenshot("Analytics with imported history", of: app)

        openCashFlow(in: app)
        XCTAssertTrue(
            app.shellElement("native.analytics.withImportedHistory").waitForExistence(timeout: shellTimeout),
            "The cash flow page states the history.")
        XCTAssertTrue(app.shellElement("native.overview.dailyChart").waitForExistence(timeout: shellTimeout))
        keepScreenshot("Cash flow with imported history", of: app)
    }

    func testPeriodWithoutImportedRecordsHasNoMark() {
        let app = launchPreparedShell(
            Self.book.expense("25").history("40", daysAgo: 40, source: Self.statement), store: UUID().uuidString,
            ShellLaunch.english)
        selectShellRoot(.analytics, in: app)
        XCTAssertTrue(app.shellElement("native.analytics.expense").waitForExistence(timeout: shellTimeout))
        setHistory("1", in: app)
        XCTAssertTrue(waitForExpense(containing: "25.00", in: app))

        let with = app.shellElement("native.analytics.withImportedHistory")
        XCTAssertFalse(with.exists, "A period with no imported records has no mark.")
        XCTAssertFalse(app.shellElement("native.analytics.withoutImportedHistory").exists)
        openCashFlow(in: app)
        XCTAssertTrue(app.shellElement("native.overview.dailyChart").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.analytics.withImportedHistory").exists, "The page has no mark.")
        keepScreenshot("Cash flow without imported records", of: app)
    }

    func testExcludedHistoryLeavesTheAnalytics() {
        let app = launchPreparedShell(
            Self.book.expense("25").history("40", source: Self.statement), store: UUID().uuidString,
            ShellLaunch.english)
        selectShellRoot(.analytics, in: app)
        let expense = app.shellElement("native.analytics.expense")
        XCTAssertTrue(expense.waitForExistence(timeout: shellTimeout))

        let without = app.shellElement("native.analytics.withoutImportedHistory")
        setHistory("1", in: app)
        XCTAssertTrue(waitForExpense(containing: "65.00", in: app), expense.label)
        XCTAssertFalse(without.exists, "Analytics with imported history state no exclusion.")
        let with = app.shellElement("native.analytics.withImportedHistory")
        XCTAssertTrue(with.waitForExistence(timeout: shellTimeout), with.debugDescription)
        setHistory("0", in: app)
        keepScreenshot("Imported history switch off", of: app)
        XCTAssertTrue(waitForExpense(containing: "25.00", in: app), expense.label)
        XCTAssertFalse(expense.label.contains("65"), expense.label)
        XCTAssertTrue(without.waitForExistence(timeout: shellTimeout), "Analytics state that history is left out.")
        XCTAssertFalse(with.exists, "Excluded history has no mark.")
        keepScreenshot("Analytics without imported history", of: app)

        app.shellRootControl(.transactions).tap()
        let imported = app.buttons.matching(
            NSPredicate(
                format: "identifier MATCHES %@ AND label CONTAINS %@", "native\\.transaction\\.[0-9A-F-]+", "40.00")
        )
        .firstMatch
        XCTAssertTrue(imported.waitForExistence(timeout: shellTimeout))
        imported.tap()
        let reports = app.shellElement("native.transaction.reportInclusion")
        for _ in 0..<6 where !reports.waitForExistence(timeout: 2) { app.swipeUp() }
        XCTAssertTrue(reports.label.contains("Excluded from analytics"), reports.label)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        selectShellRoot(.analytics, in: app)
        setHistory("1", in: app)
        XCTAssertTrue(waitForExpense(containing: "65.00", in: app), expense.label)
    }

    private func keepScreenshot(_ name: String, of app: XCUIApplication) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    private func setHistory(_ value: String, in app: XCUIApplication) {
        let toggle = app.switches["native.analytics.importedHistory"]
        _ = toggle.waitForExistence(timeout: shellTimeout)
        for _ in 0..<12 where !(toggle.exists && toggle.isHittable) { app.swipeUp() }
        XCTAssertTrue(toggle.isHittable, "The imported history switch must be reachable.")
        if toggle.value as? String != value { setShellSwitch(toggle, to: value) }
    }

    private func waitForExpense(containing text: String, in app: XCUIApplication) -> Bool {
        let expense = app.shellElement("native.analytics.expense")
        for _ in 0..<12 where !(expense.exists && expense.isHittable) { app.swipeDown() }
        let found = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", text), object: expense)
        return XCTWaiter().wait(for: [found], timeout: shellTimeout) == .completed
    }

    private func openCashFlow(in app: XCUIApplication) {
        let report = app.shellElement("native.analytics.report.cashFlow")
        for _ in 0..<8 where !(report.exists && report.isHittable) { app.swipeUp() }
        report.tap()
        XCTAssertTrue(app.shellElement("native.analytics.cashFlow").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.shellElement("native.analytics.caption").waitForNonExistence(timeout: shellTimeout),
            "The lead of the Analytics root must leave before the page checks.")
    }

    private func openFirstRecord(_ app: XCUIApplication) {
        app.shellRootControl(.transactions).tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier MATCHES %@", "native\\.transaction\\.[0-9A-F-]+")
        )
        .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        row.tap()
    }
}
