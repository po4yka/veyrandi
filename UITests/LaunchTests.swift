import XCTest

@MainActor
final class LaunchTests: XCTestCase {
    func testAppLaunchShowsHome() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Cost Of Live"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Ready to build"].exists)
        XCTAssertTrue(app.staticTexts["The app is ready for its first feature."].exists)
    }
}
