import XCTest

/// The demo Liabilities tile states the change since the start and the next debt payment.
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
}
