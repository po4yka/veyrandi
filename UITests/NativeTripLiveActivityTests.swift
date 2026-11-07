import XCTest

/// The trip Live Activity on the system surfaces: start, update, end, hidden mode, and the links back to the trip.
@MainActor
final class NativeTripLiveActivityTests: XCTestCase {
    private let tripName = "Private Tbilisi"
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    /// The widget extension can take more than ten seconds to render a new activity on a loaded Simulator.
    private let surfaceTimeout: TimeInterval = 30

    func testTripActivityKeepsPrivacyAndOpensItsTripFromEachSurface() async {
        // Start from the unlocked Home Screen.
        XCUIDevice.shared.press(.home)
        unlockIfNeeded()
        let app = await launchAcceptedShell(ShellLaunch.english)
        allowNamesAndAmounts(in: app)
        createTripForToday(in: app)

        // Start: ActivityKit starts an activity only from the foreground, so the app publishes before it leaves.
        try? await Task.sleep(for: .seconds(3))
        // The Dynamic Island shows the trip while the app is in the background.
        XCUIDevice.shared.press(.home)
        let island = activity(containing: tripName)
        XCTAssertTrue(island.waitForExistence(timeout: surfaceTimeout), "The started activity must show the trip.")
        attach("Started activity in the Dynamic Island")

        // The compact Dynamic Island opens the trip.
        island.tap()
        assertTripOpens(in: app, from: "the Dynamic Island")
        returnToOverview(in: app)

        // The Lock Screen banner shows the trip and its spent of planned figure, and opens the trip.
        lockAndWake()
        let banner = activity(containing: "Day 1 of 1")
        XCTAssertTrue(banner.waitForExistence(timeout: surfaceTimeout), "The Lock Screen must show the activity.")
        XCTAssertTrue(banner.label.contains(tripName), "Names and amounts allow the name: \(banner.label)")
        XCTAssertTrue(banner.label.contains("planned"), "Names and amounts allow the figure: \(banner.label)")
        attach("Lock Screen banner with names and amounts")
        banner.tap()
        revealApp(app)
        assertTripOpens(in: app, from: "the Lock Screen")
        returnToOverview(in: app)

        // Update: the chosen palette reaches the running activity.
        choosePalette("Sage", in: app)
        XCUIDevice.shared.press(.home)
        lockAndWake()
        let sage = activity(containing: "Day 1 of 1")
        XCTAssertTrue(sage.waitForExistence(timeout: surfaceTimeout))
        attach("Lock Screen banner with the Sage palette")
        sage.tap()
        revealApp(app)
        assertTripOpens(in: app, from: "the Sage Lock Screen")
        returnToOverview(in: app)

        // Update: hidden mode replaces the running content before the app leaves the foreground.
        let amounts = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(amounts.label, "Hide amounts")
        amounts.tap()
        XCUIDevice.shared.press(.home)
        lockAndWake()
        let hidden = activity(containing: "amounts hidden")
        XCTAssertTrue(hidden.waitForExistence(timeout: surfaceTimeout), "Hidden mode must update the activity.")
        attach("Lock Screen banner in hidden mode")
        let output = springboardText()
        for leak in [tripName, "900", "0.00", "planned"] {
            XCTAssertFalse(output.contains(leak), "Hidden mode must not show \(leak) on the Lock Screen.")
        }
        hidden.tap()
        revealApp(app)
        assertTripOpens(in: app, from: "the hidden Lock Screen")

        // End: removing the trip ends the activity.
        removeOpenTrip(in: app)
        try? await Task.sleep(for: .seconds(3))
        XCUIDevice.shared.press(.home)
        lockAndWake()
        XCTAssertTrue(
            activity(containing: "Day 1 of 1").waitForNonExistence(timeout: surfaceTimeout),
            "Removing the trip must end the activity.")
        attach("Lock Screen after the trip ends")
        unlockIfNeeded()
    }

    private func allowNamesAndAmounts(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let choice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Names and amounts")).firstMatch
        showCoreControl(choice, in: app)
        XCTAssertTrue(choice.waitForExistence(timeout: shellTimeout), "Privacy must offer Names and amounts.")
        choice.tap()
        returnToSettingsRoot(in: app)
        closeShellSheet(in: app)
    }

    private func choosePalette(_ name: String, in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let palette = app.shellElement("native.settings.palette")
        XCTAssertTrue(palette.waitForExistence(timeout: shellTimeout))
        palette.tap()
        app.buttons[name].firstMatch.tap()
        XCTAssertTrue(waitForShell(palette, property: "value", equals: name))
        returnToSettingsRoot(in: app)
        closeShellSheet(in: app)
    }

    private func createTripForToday(in app: XCUIApplication) {
        selectShellRoot(.overview, in: app)
        let new = app.buttons["native.overview.trip.new"].firstMatch
        for _ in 0..<10 where !(new.exists && new.isHittable) {
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
        attach("Overview before a new trip", app: app)
        XCTAssertTrue(new.waitForExistence(timeout: shellTimeout), "Overview must offer a new trip.")
        new.tap()
        let name = app.textFields["native.overview.trip.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap()
        name.typeText(tripName)
        app.buttons["native.overview.trip.name.done"].tap()
        let budget = app.textFields["native.overview.trip.budget"]
        showCoreControl(budget, in: app)
        budget.tap()
        budget.typeText("900")
        app.buttons["native.overview.trip.budget.done"].tap()
        let save = app.buttons["native.overview.trip.save"]
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: shellTimeout), "The new trip must save.")
        attach("Overview after the trip is saved", app: app)
    }

    private func removeOpenTrip(in app: XCUIApplication) {
        let remove = app.buttons["native.overview.trip.remove"]
        for _ in 0..<10 where !(remove.exists && remove.isHittable) {
            app.swipeUp(velocity: .slow)
        }
        remove.tap()
        // The confirmation is the other button with the same label, outside the page row.
        let confirmation = NSPredicate(
            format: "label == %@ AND identifier != %@", "Remove trip or event", "native.overview.trip.remove")
        let confirm = app.buttons.matching(confirmation).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "The removal must ask for confirmation.")
        confirm.tap()
        XCTAssertTrue(
            app.buttons["native.overview.trip.edit"].waitForNonExistence(timeout: shellTimeout),
            "The removed trip must close its page.")
    }

    /// Leaves the trip page, so the next tap on a system surface must open it again.
    private func returnToOverview(in app: XCUIApplication) {
        let edit = app.buttons["native.overview.trip.edit"]
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(edit.waitForNonExistence(timeout: shellTimeout), "The app must return to Overview.")
    }

    private func assertTripOpens(in app: XCUIApplication, from surface: String) {
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: shellTimeout), "\(surface) must open the app.")
        let edit = app.buttons["native.overview.trip.edit"]
        let opened = edit.waitForExistence(timeout: shellTimeout)
        attach("App after a tap on \(surface)", app: app)
        XCTAssertTrue(opened, "\(surface) must open the trip page.")
    }

    /// One Live Activity element on SpringBoard whose label contains the text.
    private func activity(containing text: String) -> XCUIElement {
        springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// The labels and values of one SpringBoard snapshot, without the frames and addresses of its tree.
    private func springboardText() -> String {
        let tree = springboard.debugDescription
        let pattern = /(?:label|value): '([^']*)'/
        return tree.matches(of: pattern).map { String($0.output.1) }.joined(separator: "\n")
    }

    /// The Simulator has no passcode, so the lock button locks and a second press wakes the Lock Screen.
    private func lockAndWake() {
        let device = XCUIDevice.shared
        device.perform(NSSelectorFromString("pressLockButton"))
        Thread.sleep(forTimeInterval: 1)
        device.perform(NSSelectorFromString("pressLockButton"))
        XCTAssertTrue(springboard.wait(for: .runningForeground, timeout: shellTimeout))
        // The system asks once, and later again, whether the app may keep showing Live Activities.
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Always Allow", "Allow"]))
            .firstMatch
        if allow.waitForExistence(timeout: 2) { allow.tap() }
    }

    /// A tap on the Lock Screen opens the app behind the unlock card; a swipe up shows it.
    private func revealApp(_ app: XCUIApplication) {
        let controls = [app.buttons["native.overview.trip.edit"], app.buttons["shell.toolbar.more"]]
        for _ in 0..<4 {
            Thread.sleep(forTimeInterval: 1.5)
            if controls.contains(where: { $0.exists && $0.isHittable }) { return }
            swipeUpFromBottom()
        }
    }

    private func swipeUpFromBottom() {
        let start = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.99))
        let end = start.withOffset(CGVector(dx: 0, dy: -springboard.frame.height * 0.6))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    private func unlockIfNeeded() {
        // Only the Lock Screen shows the date view; a swipe up from the Home Screen would leave the app.
        let locked = springboard.descendants(matching: .any)["lockscreen-date-view"]
        for _ in 0..<3 where locked.waitForExistence(timeout: 2) {
            swipeUpFromBottom()
            Thread.sleep(forTimeInterval: 1)
        }
    }

    private func attach(_ name: String, app: XCUIApplication? = nil) {
        let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
        let tree = XCTAttachment(string: (app ?? springboard).debugDescription)
        tree.name = name + " (tree)"
        tree.lifetime = .keepAlways
        add(tree)
    }
}
