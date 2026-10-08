import XCTest

final class ThinkingOrbTests: XCTestCase {
    @MainActor
    func testCancelReplacesStatus() {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.staticTexts["orb.status"].waitForExistence(timeout: 5))
        let cancel = app.buttons["orb.cancel"]
        XCTAssertTrue(cancel.exists)
        cancel.tap()
        XCTAssertTrue(app.staticTexts["orb.outcome"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["orb.cancel"].exists)
    }

    @MainActor
    func testOutcomesPlaybackAndStateSelection() {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let example = app.otherElements["orb.status.example"]
        XCTAssertTrue(example.waitForExistence(timeout: 5))
        let playback = app.buttons["orb.playback"]
        playback.tap()
        XCTAssertEqual(playback.label, "Play")
        let working = example.screenshot().image
        app.buttons["orb.pattern"].tap()
        let searching = app.buttons["Searching"]
        XCTAssertTrue(searching.waitForExistence(timeout: 3))
        searching.tap()
        XCTAssertTrue(app.buttons["orb.pattern"].waitForExistence(timeout: 3))
        // The status orb is decorative and hidden from accessibility; compare the drawn row.
        XCTAssertGreaterThan(ScreenshotDifference.changedPixels(working, example.screenshot().image), 20)
        playback.tap()
        XCTAssertEqual(playback.label, "Pause")
        app.buttons["orb.complete"].tap()
        let outcome = app.staticTexts["orb.outcome"]
        XCTAssertTrue(outcome.waitForExistence(timeout: 3))
        XCTAssertEqual(outcome.label, "Preview completed")
        XCTAssertFalse(app.staticTexts["orb.status"].exists)
        app.buttons["orb.restart"].tap()
        XCTAssertTrue(app.staticTexts["orb.status"].waitForExistence(timeout: 3))
        app.buttons["orb.fail"].tap()
        XCTAssertTrue(outcome.waitForExistence(timeout: 3))
        XCTAssertEqual(outcome.label, "Preview failed")
        app.buttons["orb.restart"].tap()
        let cancel = app.buttons["orb.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 3))
        XCTAssertTrue(cancel.isHittable)
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Shaping"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testRestartResumesAPausedPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let playback = app.buttons["orb.playback"]
        XCTAssertTrue(playback.waitForExistence(timeout: 5))
        playback.tap()
        XCTAssertEqual(playback.label, "Play")
        app.buttons["orb.complete"].tap()
        XCTAssertTrue(app.staticTexts["orb.outcome"].waitForExistence(timeout: 3))
        app.buttons["orb.restart"].tap()
        XCTAssertTrue(app.staticTexts["orb.status"].waitForExistence(timeout: 3))
        XCTAssertEqual(playback.label, "Pause")
    }

    @MainActor
    func testCancelUsesANativeTouchTarget() {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let cancel = app.buttons["orb.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        // A large native control reaches 44 points without extra padding inside the bezel.
        XCTAssertGreaterThanOrEqual(cancel.frame.height, 44)
        XCTAssertLessThanOrEqual(cancel.frame.height, 52)
    }

    @MainActor
    func testNativeAccessibility() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.staticTexts["orb.status"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(identifier: "orb.status").count, 1)
        XCTAssertEqual(app.buttons.matching(identifier: "orb.cancel").count, 1)
        try app.performAccessibilityAudit(for: [.sufficientElementDescription, .trait, .textClipped, .hitRegion])
    }
}
