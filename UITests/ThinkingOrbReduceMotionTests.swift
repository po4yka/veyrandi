import XCTest

/// Changes the real Simulator setting through Settings and restores its previous value.
final class ThinkingOrbReduceMotionTests: XCTestCase {
    @MainActor
    func testSystemReduceMotionFreezesTheOrbAndRestoresLivePlayback() throws {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        settings.launch()
        let control = try motionSwitch(in: settings)
        let original = try XCTUnwrap(control.value as? String)
        guard ["0", "1"].contains(original) else {
            XCTFail("Settings must report a readable Reduce Motion value before the test changes it.")
            return
        }
        defer {
            settings.activate()
            restore(original, control: control)
            settings.terminate()
        }
        guard setMotion(false, control: control) else { return }
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let row = app.descendants(matching: .any)["orb.pattern.working"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(frameDifference(row), 20, "Active processing must draw different frames.")

        settings.activate()
        guard setMotion(true, control: control) else { return }
        app.activate()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(frameDifference(row), 0, "Reduce Motion must keep one representative frame.")
        XCTAssertEqual(frameDifference(row), 0, "The representative frame must remain fixed.")
        XCTAssertTrue(app.staticTexts["orb.status"].exists)
        let cancel = app.buttons["orb.cancel"]
        XCTAssertTrue(cancel.isHittable)
        cancel.tap()
        XCTAssertTrue(app.staticTexts["orb.outcome"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["orb.outcome"].label, "Preview canceled")
        XCTAssertFalse(cancel.exists)

        settings.activate()
        guard setMotion(false, control: control) else { return }
        app.activate()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(frameDifference(row), 20, "Disabling Reduce Motion must resume live playback.")
    }

    @MainActor
    private func motionSwitch(in settings: XCUIApplication) throws -> XCUIElement {
        let control = settings.switches["Reduce Motion"].firstMatch
        if control.waitForExistence(timeout: 2) { return control }
        let accessibility = settings.buttons["com.apple.settings.accessibility"].firstMatch
        for _ in 0..<6 where !accessibility.isHittable {
            settings.swipeUp()
        }
        XCTAssertTrue(accessibility.waitForExistence(timeout: 5), settings.debugDescription)
        accessibility.tap()
        let motion = settings.buttons["MOTION_TITLE"].firstMatch
        XCTAssertTrue(motion.waitForExistence(timeout: 5), settings.debugDescription)
        motion.tap()
        return try XCTUnwrap(control.waitForExistence(timeout: 5) ? control : nil, settings.debugDescription)
    }

    @MainActor
    private func setMotion(_ enabled: Bool, control: XCUIElement) -> Bool {
        guard control.waitForExistence(timeout: 5) else {
            XCTFail("Settings must expose the Reduce Motion switch.")
            return false
        }
        let expected = enabled ? "1" : "0"
        if control.value as? String != expected {
            // Settings exposes the label and switch as one wide element. The control is at its trailing edge.
            control.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5))
                .withOffset(CGVector(dx: -24, dy: 0)).tap()
        }
        let value = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: control)
        let result = XCTWaiter.wait(for: [value], timeout: 5)
        XCTAssertEqual(result, .completed, "The system Reduce Motion setting must change.")
        return result == .completed
    }

    @MainActor
    private func restore(_ value: String, control: XCUIElement) {
        _ = setMotion(value == "1", control: control)
    }

    /// The interval measures actual frame changes; it does not wait for UI readiness.
    @MainActor
    private func frameDifference(_ element: XCUIElement) -> Int {
        let first = element.screenshot().image
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Observe processing frames")], timeout: 0.5)
        return ScreenshotDifference.changedPixels(first, element.screenshot().image)
    }
}
