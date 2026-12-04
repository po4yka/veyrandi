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
}
