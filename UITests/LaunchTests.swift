import XCTest

@MainActor
final class LaunchTests: XCTestCase {
    func testAppLaunchShowsHome() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US_POSIX"]
        defer { app.terminate() }
        app.launch()
        XCTAssertTrue(app.navigationBars["Veyrandi"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["home.title"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["home.description"].waitForExistence(timeout: 10))
    }
}
