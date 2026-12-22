import XCTest

extension NativeOverviewTests {
    func testOverviewAmountsFollowTheLifeTimeUnitAndHide() {
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.fullOverview + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        let mode = app.segmentedControls["native.overview.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: shellTimeout))
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))

        let next = app.staticTexts["native.overview.tile.liabilities.next"]
        revealOnRoot(next, in: app)
        assertTime(next.label, "next payment")
        let goalFigure = app.descendants(matching: .any).matching(identifier: "native.overview.tile.goals.amount")
            .firstMatch
        revealOnRoot(goalFigure, in: app)
        assertTime(goalFigure.label, "goal funded")
        let category = app.buttons.matching(
            NSPredicate(format: "label MATCHES %@", ".*%, [0-9][0-9.,]* (minutes?|hours?|work days?)")
        ).firstMatch
        revealOnRoot(category, in: app)
        capture(app, name: "Overview tiles and categories, life time")

        revealOnRoot(mode, in: app)
        mode.buttons["Over time"].tap()
        let days = app.buttons["native.overview.days"]
        revealOnRoot(days, in: app)
        days.tap()
        XCTAssertTrue(app.navigationBars["Daily expense"].waitForExistence(timeout: shellTimeout))
        assertTimeOnly(in: app, "days list")
        let spendingDay = app.buttons.matching(
            NSPredicate(format: "label MATCHES %@", ".* [1-9][0-9.,]* (minutes?|hours?|work days?)")
        ).firstMatch
        XCTAssertTrue(spendingDay.waitForExistence(timeout: shellTimeout))
        spendingDay.tap()
        let legend = app.descendants(matching: .any).matching(identifier: "native.overview.dayLegend").firstMatch
        revealOnRoot(legend, in: app)
        assertTime(legend.descendants(matching: .any).element(boundBy: 0).label, "day legend")
        capture(app, name: "Selected day legend, life time")

        revealOnRoot(mode, in: app)
        mode.buttons["Flow"].tap()
        let flowList = app.buttons["Show flow as a list"]
        revealOnRoot(flowList, in: app)
        flowList.tap()
        XCTAssertTrue(app.navigationBars["Cash flow"].waitForExistence(timeout: shellTimeout))
        assertTimeOnly(in: app, "cash flow list")
        capture(app, name: "Cash flow list, life time")
        app.navigationBars.buttons.firstMatch.tap()

        let amounts = revealRootMoreItem("shell.more.amounts", in: app)
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        let funded = app.descendants(matching: .any).matching(identifier: "native.overview.tile.goals.amount")
            .firstMatch
        revealOnRoot(funded, in: app)
        XCTAssertEqual(funded.label, "Amounts are hidden")
        XCTAssertFalse(next.exists, "Hidden amounts must hide the next payment line.")
    }

    private func revealOnRoot(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 where !element.exists { app.swipeDown() }
        reveal(element, in: app)
    }

    private func assertTime(_ label: String, _ site: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNotNil(
            label.range(of: "[0-9][0-9.,]* (minutes?|hours?|work days?)", options: .regularExpression),
            "\(site): \(label)", file: file, line: line)
        XCTAssertFalse(label.contains("€") || label.contains("euro"), "\(site): \(label)", file: file, line: line)
    }

    private func assertTimeOnly(in app: XCUIApplication, _ site: String, line: UInt = #line) {
        let time = app.descendants(matching: .any).matching(
            NSPredicate(format: "label MATCHES %@", ".*[0-9][0-9.,]* (minutes?|hours?|work days?).*"))
        XCTAssertTrue(time.firstMatch.waitForExistence(timeout: shellTimeout), site, line: line)
        let money = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "€", "euro"))
        XCTAssertTrue(
            money.firstMatch.waitForNonExistence(timeout: shellTimeout),
            "\(site) must not show money: \(money.firstMatch.label)", line: line)
    }
}
