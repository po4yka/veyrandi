import XCTest

extension NativeOverviewTests {
    func testLiabilitiesTileStatesTheChangeAndTheNextPayment() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let next = app.staticTexts["native.overview.tile.liabilities.next"]
        reveal(next, in: app)
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(next.label.hasPrefix("Next payment €250.00 on "), next.label)
        let change = app.staticTexts["native.overview.tile.liabilities.change"]
        XCTAssertTrue(change.exists)
        XCTAssertTrue(change.label.contains(" since "), change.label)
        capture(app, name: "Liabilities tile")
    }

    func testWeekTileShowsLifeTimeInsteadOfMoney() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let week = app.staticTexts["native.overview.tile.week.amount"]
        reveal(week, in: app)
        XCTAssertTrue(week.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(week.label.contains("hour") || week.label.contains("minute"), week.label)
        XCTAssertFalse(week.label.contains("€") || week.label.contains("euro"), week.label)
    }

    func testTopSpendingFollowsTheUnitAndBothTilesHide() {
        var app = launchWeekTiles(unit: "time")
        var top = app.staticTexts["native.overview.tile.topSpending.amount"]
        reveal(top, in: app)
        XCTAssertTrue(top.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(top.label.contains("hour") || top.label.contains("minute"), top.label)
        XCTAssertFalse(top.label.contains("€") || top.label.contains("euro"), top.label)
        capture(app, name: "Top spending, life time")

        app = launchWeekTiles(unit: "money")
        top = app.staticTexts["native.overview.tile.topSpending.amount"]
        reveal(top, in: app)
        XCTAssertTrue(top.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(top.label.contains("€") || top.label.contains("euro"), top.label)

        app = launchWeekTiles(unit: "time")
        let amounts = revealRootMoreItem("shell.more.amounts", in: app)
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        for tile in ["week", "topSpending"] {
            let amount = app.staticTexts["native.overview.tile.\(tile).amount"]
            reveal(amount, in: app)
            XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout), tile)
            XCTAssertEqual(amount.label, "Amounts are hidden", tile)
        }
        capture(app, name: "Week tiles, hidden")
    }

    private func launchWeekTiles(unit: String) -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let control = app.buttons["shell.unitSwitch.\(unit)"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        control.tap()
        XCTAssertTrue(control.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        return app
    }
}
