import XCTest

/// Checks the rendered orb through screenshots: the orb is hidden from accessibility.
final class ThinkingOrbLifecycleTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testPauseFreezesThePhaseAndPlayResumesMotion() {
        let app = launch()
        let row = patternRow(in: app)
        XCTAssertTrue(isMoving(row), "An active orb must draw new frames.")
        app.buttons["orb.playback"].tap()
        XCTAssertFalse(isMoving(row), "A paused orb must keep one frame.")
        app.buttons["orb.playback"].tap()
        XCTAssertTrue(isMoving(row), "Play must resume drawing.")
    }

    @MainActor
    func testBackgroundRetainsAPausedPhaseAndForegroundResumesMotion() {
        let app = launch()
        let row = patternRow(in: app)
        app.buttons["orb.playback"].tap()
        let paused = row.screenshot().image
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(
            ScreenshotDifference.changedPixels(paused, row.screenshot().image), 0,
            "A paused phase must survive the background.")
        app.buttons["orb.playback"].tap()
        XCTAssertTrue(isMoving(row))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(isMoving(row), "An active orb must resume after the scene becomes active.")
    }

    @MainActor
    func testScrollingBackResumesMotion() {
        let app = launch()
        let row = patternRow(in: app)
        app.swipeUp()
        app.swipeUp()
        app.swipeDown()
        app.swipeDown()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(isMoving(row), "An orb must resume when it scrolls back into view.")
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    @MainActor
    private func patternRow(in app: XCUIApplication) -> XCUIElement {
        let row = app.descendants(matching: .any)["orb.pattern.working"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        return row
    }

    /// Compares two screenshots taken half a second apart.
    @MainActor
    private func isMoving(_ element: XCUIElement) -> Bool {
        let first = element.screenshot().image
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Next frames")], timeout: 0.5)
        return ScreenshotDifference.changedPixels(first, element.screenshot().image) > 20
    }
}
