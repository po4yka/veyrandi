import XCTest

@MainActor
final class NativeWelcomeTests: XCTestCase {
    private let arguments = ["-native-test-store", UUID().uuidString, "-native-test-welcome"]

    func testOwnDataOpensFirstSetupAndTheWelcomeDoesNotReturn() {
        let app = launchShell(ShellLaunch.english + arguments)
        assertWelcome(in: app)
        relaunch(app)
        assertWelcome(in: app)
        app.buttons["native.welcome.startOwn"].tap()
        assertFirstSetup(in: app)
        relaunch(app)
        assertFirstSetup(in: app)
    }

    func testExampleOpensOverviewAndItsExitOpensFirstSetup() {
        let app = launchShell(ShellLaunch.english + arguments)
        assertWelcome(in: app)
        app.buttons["native.welcome.example"].tap()
        assertExample(in: app)
        relaunch(app)
        assertExample(in: app)
        app.buttons["native.overview.demo.startOwn"].tap()
        assertFirstSetup(in: app)
        relaunch(app)
        assertFirstSetup(in: app)
    }

    func testBothChoicesStayReachableAtTheLargestTextSizeInRussian() {
        let app = launchShell(ShellLaunch.russian + ShellLaunch.largestText + arguments)
        assertWelcome(in: app)
        let example = app.buttons["native.welcome.example"]
        for _ in 0..<6 where !example.isHittable { app.swipeUp() }
        XCTAssertTrue(example.isHittable)
        for _ in 0..<6 where !app.buttons["native.welcome.startOwn"].isHittable { app.swipeDown() }
        app.buttons["native.welcome.startOwn"].tap()
        assertFirstSetup(in: app)
    }

    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
    }

    private func assertWelcome(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["native.welcome.title"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.welcome.startOwn"].exists)
        XCTAssertTrue(app.buttons["native.welcome.example"].exists)
        XCTAssertFalse(app.staticTexts["native.overview.demo.label"].exists)
        XCTAssertEqual(app.tabBars.count, 0)
    }

    private func assertExample(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["native.overview.demo.label"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.overview.block.cashFlow").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["native.welcome.title"].exists)
    }

    private func assertFirstSetup(in app: XCUIApplication) {
        XCTAssertTrue(app.buttons["native.setup.color.slate"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["native.setup.title"].isHittable, "No form must cover the first page.")
        XCTAssertFalse(app.staticTexts["native.welcome.title"].exists)
        XCTAssertFalse(app.staticTexts["native.overview.demo.label"].exists)
    }
}
