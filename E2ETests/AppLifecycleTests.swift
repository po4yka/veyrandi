import XCTest

/// Drives the installed app through a background, a resume, a process stop, and a relaunch. It uses the helpers of
/// the UI tests (`UITests/ShellUITestSupport.swift`, compiled into this bundle too), so both bundles find a tab and
/// wait for an element in the same way.
@MainActor
final class AppLifecycleTests: XCTestCase {
    private static let titles = ["Overview", "Transactions", "Planning", "Capital", "Analytics"]

    func testShellSurvivesBackgroundResumeAndProcessRelaunch() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        assertShell(in: app, checkpoint: "Cold launch")

        selectShellRoot(.analytics, in: app)
        let hide = openShellMoreMenu(root: .analytics, in: app)
        XCTAssertEqual(hide.label, "Hide amounts")
        chooseShellMenuItem(hide, root: .analytics)
        shellContextItem(.analytics, in: app).tap()
        XCTAssertTrue(app.shellElement("native.analysis.context").waitForExistence(timeout: shellTimeout))
        attach(app, checkpoint: "Ask AI open with amounts hidden")

        XCUIDevice.shared.press(.home)
        let background = NSPredicate(
            format: "state == %@ OR state == %@",
            NSNumber(value: XCUIApplication.State.runningBackground.rawValue),
            NSNumber(value: XCUIApplication.State.runningBackgroundSuspended.rawValue)
        )
        let backgroundExpectation = XCTNSPredicateExpectation(predicate: background, object: app)
        XCTAssertEqual(
            XCTWaiter.wait(for: [backgroundExpectation], timeout: shellTimeout),
            .completed,
            "The app must enter a background state after pressing Home."
        )

        app.activate()
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: shellTimeout), "The app must be in the foreground at Resume.")
        XCTAssertTrue(app.shellElement("native.analysis.context").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            app.shellElement("shell.privacy.cover").waitForNonExistence(timeout: shellTimeout),
            "The privacy cover must fade out after the resume."
        )
        assertShellTabs(Self.titles, selected: .analytics, in: app)
        attach(app, checkpoint: "Resume")

        app.navigationBars.buttons["BackButton"].tap()
        let amounts = openShellMoreMenu(root: .analytics, in: app)
        XCTAssertEqual(amounts.label, "Show amounts", "Amounts must stay hidden across the resume.")
        attach(app, checkpoint: "Back on Analytics with amounts hidden")

        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: shellTimeout), "The app process must stop.")
        app.launch()
        assertShell(in: app, checkpoint: "Process relaunch")
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        let account = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shell fixture account")).firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(
            account.exists,
            "The real saved account must remain in the same store after relaunch.")
        XCTAssertFalse(
            app.shellElement("native.analysis.context").exists, "No page may be open after a relaunch.")
        let relaunched = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(relaunched.label, "Hide amounts", "Amounts must be shown after a relaunch.")
    }

    /// Asserts the shell after a launch: the five tabs with Overview selected, the avatar, and Add.
    private func assertShell(in app: XCUIApplication, checkpoint: String) {
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: shellTimeout),
            "The app must be in the foreground at \(checkpoint)."
        )
        assertShellTabs(Self.titles, selected: .overview, in: app)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        attach(app, checkpoint: checkpoint)
    }

    private func attach(_ app: XCUIApplication, checkpoint: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = checkpoint
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
