import XCTest

@MainActor
final class AppLifecycleTests: XCTestCase {
    func testHomeSurvivesBackgroundResumeAndProcessRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US_POSIX"]
        defer { app.terminate() }

        app.launch()
        assertHome(in: app, checkpoint: "Cold launch")

        XCUIDevice.shared.press(.home)
        let background = NSPredicate(
            format: "state == %@ OR state == %@",
            NSNumber(value: XCUIApplication.State.runningBackground.rawValue),
            NSNumber(value: XCUIApplication.State.runningBackgroundSuspended.rawValue)
        )
        let backgroundExpectation = XCTNSPredicateExpectation(predicate: background, object: app)
        XCTAssertEqual(
            XCTWaiter.wait(for: [backgroundExpectation], timeout: 10),
            .completed,
            "The app must enter a background state after pressing Home."
        )

        app.activate()
        assertHome(in: app, checkpoint: "Resume")

        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 10), "The app process must stop.")
        app.launch()
        assertHome(in: app, checkpoint: "Process relaunch")
    }

    private func assertHome(in app: XCUIApplication, checkpoint: String) {
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: 10),
            "The app must be in the foreground at \(checkpoint)."
        )
        XCTAssertTrue(app.navigationBars["Cost Of Life (CoL)"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Ready to build"].waitForExistence(timeout: 10))
        XCTAssertTrue(
            app.staticTexts["The app is ready for its first feature."].waitForExistence(timeout: 10)
        )

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = checkpoint
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
