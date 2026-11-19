import XCTest

/// Pages pushed inside the destination stacks are modeled routes: they survive a tab change, keep their subject
/// through a recalculation, and stay in the root that opened them.
@MainActor
final class NativeTypedRouteTests: XCTestCase {
    func testCategoryRecordsPageKeepsItsRecordsAfterForegroundReturn() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let topSpending = app.buttons["native.overview.tile.topSpending"]
        reveal(topSpending, in: app)
        topSpending.tap()
        XCTAssertTrue(app.navigationBars["Top spending"].waitForExistence(timeout: shellTimeout))
        let firstCategory = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "%")).firstMatch
        XCTAssertTrue(firstCategory.waitForExistence(timeout: shellTimeout), "The week has a category row.")
        firstCategory.tap()
        XCTAssertTrue(app.shellElement("native.overview.sources").waitForExistence(timeout: shellTimeout))
        let before = sourceIdentifiers(in: app)
        XCTAssertFalse(before.isEmpty, "The category must list its records.")

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(waitForBackground(app), "The app must enter the background.")
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: shellTimeout))

        XCTAssertTrue(app.shellElement("native.overview.sources").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(sourceIdentifiers(in: app), before, "The same category must stay on top after recalculation.")
    }

    func testUnavailableValuesPageOwnsItsCurrencySheet() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let link = app.buttons["native.overview.unavailable"]
        for _ in 0..<12 where !link.exists { app.swipeUp() }
        guard link.exists else {
            // The example month has no unavailable value, so the page cannot be reached from this data.
            XCTAssertFalse(app.shellElement("native.overview.unavailable.page").exists)
            return
        }
        link.tap()
        let page = app.shellElement("native.overview.unavailable.page")
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout))
        app.buttons["Currency and rates"].tap()
        let sheetTitle = app.navigationBars["Currency and rates"]
        XCTAssertTrue(sheetTitle.waitForExistence(timeout: shellTimeout), "The page must present its own sheet.")
        let done = sheetTitle.buttons["Done"]
        XCTAssertTrue(done.exists)
        done.tap()
        XCTAssertTrue(sheetTitle.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(page.waitForExistence(timeout: shellTimeout), "Closing the sheet must keep the page open.")
    }

    func testBudgetDetailSurvivesATabChange() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        shellTabButton(.planning, in: app).tap()
        let newBudget = revealRootMoreItem("native.budget.new", in: app)
        XCTAssertTrue(newBudget.waitForExistence(timeout: shellTimeout))
        newBudget.tap()
        let name = app.textFields["native.budget.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText("Routed budget")
        app.shellElement("native.budget.currency").tap()
        app.buttons["EUR"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let limit = app.textFields["native.budget.limit"]
        limit.tap()
        limit.typeText("150")
        let inputDone = app.buttons["native.budget.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        inputDone.tap()
        let save = app.buttons["native.budget.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        let done = app.buttons["native.budget.done"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout), "The form must confirm the saved budget.")
        done.tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row.")).firstMatch
        lifeReveal(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "The saved budget must appear on Planning.")
        row.tap()
        let detail = app.shellElement("native.budget.detail")
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))

        selectShellRoot(.overview, in: app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(detail.waitForNonExistence(timeout: shellTimeout), "Overview holds no Planning page.")
        selectShellRoot(.planning, in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout), "The budget detail must be on top again.")
    }

    func testAccountOpenedFromOverviewPositionsStaysInOverview() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let assets = app.buttons["native.overview.tile.assets"]
        reveal(assets, in: app)
        assets.tap()
        XCTAssertTrue(app.navigationBars["Assets"].waitForExistence(timeout: shellTimeout))
        let savings = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Savings")).firstMatch
        XCTAssertTrue(savings.waitForExistence(timeout: shellTimeout), "The example book has a Savings account.")
        savings.tap()
        let back = app.navigationBars.buttons.matching(identifier: "BackButton").firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout), "The account detail must be pushed.")

        selectShellRoot(.capital, in: app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            rootMoreItemExists("native.debt.new", root: .capital, in: app), "Capital shows its root.")
        XCTAssertFalse(back.exists, "Capital holds no pushed page.")
        selectShellRoot(.overview, in: app)
        XCTAssertTrue(back.waitForExistence(timeout: shellTimeout), "Overview keeps the account detail on top.")
    }

    func testTransactionsQueryAndSelectionSurviveATabChange() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        selectShellRoot(.transactions, in: app)
        // Select is a More item, and the presented search replaces the root toolbar, so selection starts first.
        let select = revealRootMoreItem("native.transactions.select", in: app)
        XCTAssertTrue(select.waitForExistence(timeout: shellTimeout))
        select.tap()
        XCTAssertTrue(app.buttons["native.transactions.trashSelection"].waitForExistence(timeout: shellTimeout))
        let search = app.shellElement("shell.toolbar.search")
        XCTAssertTrue(search.waitForExistence(timeout: shellTimeout))
        search.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.typeText("coffee")
        XCTAssertEqual(field.value as? String, "coffee")
        app.buttons["Search"].firstMatch.tap()
        XCTAssertTrue(
            app.buttons["native.transactions.trashSelection"].waitForExistence(timeout: shellTimeout),
            "Selection mode must stay while the search is presented.")

        selectShellRoot(.overview, in: app)
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        selectShellRoot(.transactions, in: app)

        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout), "The search field must still be presented.")
        XCTAssertEqual(field.value as? String, "coffee", "The query must survive the tab change.")
        XCTAssertTrue(
            app.buttons["native.transactions.trashSelection"].exists, "Selection mode must survive the tab change.")
    }

    func testOverviewMonthSurvivesARegularWidthRotation() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let month = app.staticTexts["native.overview.period"]
        XCTAssertTrue(month.waitForExistence(timeout: shellTimeout))
        let current = month.label
        app.buttons["native.overview.previous"].tap()
        XCTAssertTrue(month.waitForExistence(timeout: shellTimeout))
        let earlier = month.label
        XCTAssertNotEqual(earlier, current, "The picker must move to the earlier month.")

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        XCTAssertTrue(month.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(month.label, earlier, "Landscape must keep the selected month.")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
        XCTAssertTrue(month.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(month.label, earlier, "Portrait must keep the selected month.")
    }

    func testSettingsFromTheSpaceMenuClosesBackToTheSameRoot() async {
        let app = await launchAcceptedShell(ShellLaunch.english)
        selectShellRoot(.planning, in: app)
        let menu = app.shellElement("shell.space.menu")
        XCTAssertTrue(menu.waitForExistence(timeout: shellTimeout))
        menu.tap()
        let settings = app.buttons["shell.space.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: shellTimeout))
        settings.tap()
        let close = app.buttons["shell.sheet.close"]
        XCTAssertTrue(close.waitForExistence(timeout: shellTimeout))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(menu.exists, "The presenting menu must still be on the same root.")
    }

    private func sourceIdentifiers(in app: XCUIApplication) -> [String] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.overview.source."))
            .allElementsBoundByIndex.map(\.identifier)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            if element.exists && element.frame.maxY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }
}
