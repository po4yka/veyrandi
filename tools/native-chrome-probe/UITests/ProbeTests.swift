import XCTest

// Saves one screenshot per state. The script sets PROBE_OUT and PROBE_TAG through TEST_RUNNER_ variables.
final class ProbeTests: XCTestCase {
    @MainActor
    func testShots() throws {
        let out = try XCTUnwrap(ProcessInfo.processInfo.environment["PROBE_OUT"])
        let tag = ProcessInfo.processInfo.environment["PROBE_TAG"] ?? "light"
        func shot(_ name: String) throws {
            sleep(2) // let the glass and the system animations settle
            let data = XCUIScreen.main.screenshot().pngRepresentation
            try data.write(to: URL(fileURLWithPath: "\(out)/\(tag)_\(name).png"))
        }
        let app = XCUIApplication()
        app.launch()
        try shot("01_top")
        app.swipeUp()
        try shot("02_scrolled")
        app.swipeDown()
        app.swipeDown()
        XCTAssertTrue(app.buttons["More"].firstMatch.waitForExistence(timeout: 10))
        app.buttons["More"].firstMatch.tap()
        try shot("03_menu")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        XCTAssertTrue(app.buttons["Medium sheet"].firstMatch.waitForExistence(timeout: 10))
        app.buttons["Medium sheet"].firstMatch.tap()
        try shot("04_medium")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        sleep(1)
        XCTAssertTrue(app.buttons["Large sheet"].firstMatch.waitForExistence(timeout: 10))
        app.buttons["Large sheet"].firstMatch.tap()
        try shot("05_large")
        app.swipeDown(velocity: .fast)
        sleep(1)
        XCTAssertTrue(app.tabBars.buttons["Transactions"].firstMatch.waitForExistence(timeout: 10))
        app.tabBars.buttons["Transactions"].firstMatch.tap()
        try shot("06_lens")
    }
}
