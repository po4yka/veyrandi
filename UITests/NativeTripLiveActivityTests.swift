import XCTest

@MainActor
final class NativeTripLiveActivityTests: XCTestCase {
    private let tripName = "Private Tbilisi"
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let surfaceTimeout: TimeInterval = 30

    func testTripActivityKeepsPrivacyAndOpensItsTripFromEachSurface() {
        XCUIDevice.shared.press(.home)
        unlockIfNeeded()
        let app = launchPreparedShell(.shellFixture, ShellLaunch.english)
        turnOnTripActivity(in: app)
        createTripForToday(in: app)

        let island = activity(containing: "Day 1")
        XCTAssertTrue(showStartedActivity(island, from: app), "The started activity must show the trip.")
        assertGenericActivity()
        attach("Started activity in the Dynamic Island")

        island.tap()
        assertTripOpens(in: app, from: "the Dynamic Island")
        returnToOverview(in: app)

        lockAndWake()
        let banner = activity(containing: "Day 1 of 1")
        XCTAssertTrue(banner.waitForExistence(timeout: surfaceTimeout), "The Lock Screen must show the activity.")
        assertGenericActivity()
        attach("Generic Lock Screen banner")
        banner.tap()
        revealApp(app)
        assertTripOpens(in: app, from: "the Lock Screen")
        returnToOverview(in: app)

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

        let amounts = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(amounts.label, "Hide amounts")
        amounts.tap()
        XCUIDevice.shared.press(.home)
        lockAndWake()
        let hidden = activity(containing: "Day 1 of 1")
        XCTAssertTrue(hidden.waitForExistence(timeout: surfaceTimeout), "The generic activity must stay available.")
        assertGenericActivity()
        attach("Generic Lock Screen banner with hidden amounts")
        hidden.tap()
        revealApp(app)
        assertTripOpens(in: app, from: "the hidden Lock Screen")

        removeOpenTrip(in: app)
        XCUIDevice.shared.press(.home)
        lockAndWake()
        XCTAssertTrue(
            activity(containing: "Day 1 of 1").waitForNonExistence(timeout: surfaceTimeout),
            "Removing the trip must end the activity.")
        attach("Lock Screen after the trip ends")
        unlockIfNeeded()
    }

    private func assertGenericActivity() {
        let output = springboardText()
        for leak in [tripName, "900", "0.00", "planned"] {
            XCTAssertFalse(output.contains(leak), "The system surface must not show \(leak).")
        }
    }

    private func turnOnTripActivity(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("notifications", in: app)
        let toggle = app.shellElement("native.settings.tripLiveActivity")
        for _ in 0..<4 { guard !toggle.waitForExistence(timeout: 5) else { break }; app.swipeUp() }
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout), "Settings must offer Trip on Lock Screen.")
        for _ in 0..<4 { guard !toggle.isHittable else { break }; app.swipeUp() }
        XCTAssertEqual(toggle.value as? String, "0", "Trip on Lock Screen must start off.")
        setShellSwitch(toggle, to: "1")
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
        selectShellRoot(.analytics, in: app)
        let trips = app.buttons["native.analytics.trips"].firstMatch
        for _ in 0..<10 {
            guard !(trips.exists && trips.isHittable) else { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(trips.waitForExistence(timeout: shellTimeout), "Analytics must offer Trips and events.")
        trips.tap()
        let new = app.buttons["native.overview.trip.new"].firstMatch
        attach("Trips and events before a new trip", app: app)
        XCTAssertTrue(new.waitForExistence(timeout: shellTimeout), "Trips and events must offer a new trip.")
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
        selectShellRoot(.overview, in: app)
        attach("Overview after the trip is saved", app: app)
    }

    private func removeOpenTrip(in app: XCUIApplication) {
        let remove = app.buttons["native.overview.trip.remove"]
        for _ in 0..<10 {
            guard !(remove.exists && remove.isHittable) else { break }
            app.swipeUp(velocity: .slow)
        }
        remove.tap()
        let confirmation = NSPredicate(
            format: "label == %@ AND identifier != %@", "Remove trip or event", "native.overview.trip.remove")
        let confirm = app.buttons.matching(confirmation).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "The removal must ask for confirmation.")
        confirm.tap()
        XCTAssertTrue(
            app.buttons["native.overview.trip.edit"].waitForNonExistence(timeout: shellTimeout),
            "The removed trip must close its page.")
    }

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

    private func showStartedActivity(_ island: XCUIElement, from app: XCUIApplication) -> Bool {
        for _ in 0..<3 {
            XCUIDevice.shared.press(.home)
            if island.waitForExistence(timeout: surfaceTimeout / 3) { return true }
            app.activate()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: shellTimeout))
        }
        return island.exists
    }

    private func activity(containing text: String) -> XCUIElement {
        springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func springboardText() -> String {
        let tree = springboard.debugDescription
        let pattern = /(?:label|value): '([^']*)'/
        return tree.matches(of: pattern).map { String($0.output.1) }.joined(separator: "\n")
    }

    private func lockAndWake() {
        let device = XCUIDevice.shared
        device.perform(NSSelectorFromString("pressLockButton"))
        _ = springboard.descendants(matching: .any)["lockscreen-date-view"].waitForExistence(timeout: 1)
        device.perform(NSSelectorFromString("pressLockButton"))
        XCTAssertTrue(springboard.wait(for: .runningForeground, timeout: shellTimeout))
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Always Allow", "Allow"]))
            .firstMatch
        if allow.waitForExistence(timeout: 2) { allow.tap() }
    }

    private func revealApp(_ app: XCUIApplication) {
        let controls = [app.buttons["native.overview.trip.edit"], app.buttons["shell.toolbar.more"]]
        for _ in 0..<4 {
            let deadline = Date(timeIntervalSinceNow: 1.5)
            while Date() < deadline {
                if controls.contains(where: { $0.exists && $0.isHittable }) { return }
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
            }
            swipeUpFromBottom()
        }
    }

    private func swipeUpFromBottom() {
        let start = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.99))
        let end = start.withOffset(CGVector(dx: 0, dy: -springboard.frame.height * 0.6))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    private func unlockIfNeeded() {
        let locked = springboard.descendants(matching: .any)["lockscreen-date-view"]
        for _ in 0..<3 {
            guard locked.waitForExistence(timeout: 2) else { break }
            swipeUpFromBottom()
            _ = locked.waitForNonExistence(timeout: 1)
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
