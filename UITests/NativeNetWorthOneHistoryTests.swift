import XCTest

@MainActor
final class NativeNetWorthOneHistoryTests: XCTestCase {
    private let monthEnds = ["2026-03-31", "2026-04-30", "2026-05-31", "2026-06-30", "2026-07-31"]

    func testCapitalShowAsListStaysOnCapitalAndBothPagesListTheSameMonthEnds() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.capital, in: app)
        let list = app.buttons["native.chart.netWorthHistory.list"]
        XCTAssertTrue(list.waitForExistence(timeout: shellTimeout), "Capital draws the history from saved month ends.")
        XCTAssertTrue(app.shellElement("native.chart.netWorthHistory.plot").exists, "Six month ends draw the line.")
        reveal(list, in: app)
        list.tap()
        let saved = app.descendants(matching: .any).matching(identifier: "native.capital.snapshot.monthEnd")
        let reached = pollUntil { saved.firstMatch.exists && saved.firstMatch.isHittable }
        XCTAssertEqual(reached, .completed, "Show as list brings the first snapshot onto the screen.")
        let top = saved.firstMatch.label
        XCTAssertTrue(top.contains("9,858.47"), "The newest snapshot is at the top of the list. Label: \(top)")
        XCTAssertTrue(shellTabButton(.capital, in: app).isSelected, "Show as list keeps the Capital tab.")
        var capitalLabels = Set(saved.allElementsBoundByIndex.map(\.label))
        for _ in 0..<4 {
            app.swipeUp()
            capitalLabels.formUnion(saved.allElementsBoundByIndex.map(\.label))
        }
        attach(app, "Capital snapshots after Show as list", hierarchy: true)

        selectShellRoot(.overview, in: app)
        let tile = app.buttons["native.overview.tile.netWorth"]
        revealNativeOverview(tile, in: app)
        tile.tap()
        let netWorthList = app.buttons["native.chart.netWorthHistory.list"]
        XCTAssertTrue(netWorthList.waitForExistence(timeout: shellTimeout))
        reveal(netWorthList, in: app)
        netWorthList.tap()
        let rowQuery = NSPredicate(format: "identifier BEGINSWITH %@", "native.chart.netWorthHistory.list.row.")
        let rows = app.buttons.matching(rowQuery)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout))
        let identifiers = rows.allElementsBoundByIndex.map(\.identifier)
        XCTAssertEqual(identifiers, identifiers.sorted(by: >), "The Net worth list shows the newest snapshot first.")
        for (date, amount) in zip(monthEnds, ["6,950.00", "8,355.25", "8,865.25", "9,295.25", "9,635.25"]) {
            let row = app.buttons["native.chart.netWorthHistory.list.row." + date]
            reveal(row, in: app)
            XCTAssertTrue(row.label.contains(amount), "\(date) on Net worth: \(row.label)")
            XCTAssertTrue(
                capitalLabels.contains { $0.contains(amount) }, "\(date) on Capital: \(capitalLabels)")
        }
        attach(app, "Net worth snapshots", hierarchy: false)
    }

    func testAHistoryWithNoComparableChangeShowsNoUnavailableChange() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        selectShellRoot(.capital, in: app)
        assertNoEmptyChange(in: app, place: "Capital")
        selectShellRoot(.overview, in: app)
        let tile = app.buttons["native.overview.tile.netWorth"]
        revealNativeOverview(tile, in: app)
        tile.tap()
        assertNoEmptyChange(in: app, place: "Net worth")
    }

    func testAnOpenNetWorthPageFollowsAnEditOfTwoThousand() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        let tile = app.buttons["native.overview.tile.netWorth"]
        revealNativeOverview(tile, in: app)
        tile.tap()
        let figure = app.shellElement("native.chart.balanceBar")
        XCTAssertTrue(figure.waitForExistence(timeout: shellTimeout))
        let before = figure.label
        XCTAssertTrue(before.contains("11,881.50"), "The demo net worth. Label: \(before)")

        selectShellRoot(.transactions, in: app)
        await saveExpense("2000", in: app)
        selectShellRoot(.overview, in: app)
        XCTAssertTrue(figure.waitForExistence(timeout: shellTimeout), "The Net worth page stays open.")
        let followed = pollUntil { figure.label.contains("9,881.50") }
        XCTAssertEqual(followed, .completed, "The open page follows the edit. Label: \(figure.label)")
        attach(app, "Net worth after an expense of 2,000", hierarchy: false)
    }

    private func assertNoEmptyChange(in app: XCUIApplication, place: String) {
        let plot = app.shellElement("native.chart.netWorthHistory.plot")
        XCTAssertTrue(plot.waitForExistence(timeout: shellTimeout), "\(place) draws the history.")
        reveal(plot, in: app)
        let readout = app.shellElement("native.chart.netWorthHistory.readout")
        XCTAssertTrue(readout.exists, "\(place) keeps the dates of the history.")
        XCTAssertFalse(readout.label.contains("Unavailable"), "\(place) shows no empty change: \(readout.label)")
        XCTAssertFalse(readout.label.contains("Change"), "\(place) shows no change caption: \(readout.label)")
        attach(app, "\(place) history with no change", hierarchy: false)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            if element.exists && element.frame.maxY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }

    private func attach(_ app: XCUIApplication, _ name: String, hierarchy: Bool) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
        if hierarchy {
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = name + " hierarchy"
            tree.lifetime = .keepAlways
            add(tree)
        }
    }

    private func saveExpense(_ amount: String, in app: XCUIApplication) async {
        let open = app.shellElement("shell.toolbar.add")
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady)
        open.tap()
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout))
        manual.tap()
        let account = app.shellElement("native.entry.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        let everyday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Everyday")).firstMatch
        XCTAssertTrue(everyday.waitForExistence(timeout: shellTimeout))
        everyday.tap()
        let field = app.textFields["native.entry.amount"]
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        field.tap()
        field.typeText(amount)
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
    }
}
