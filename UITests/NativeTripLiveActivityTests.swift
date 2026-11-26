import XCTest

@MainActor
final class NativeTripLiveActivityTests: XCTestCase {
    private let tripName = "Private Tbilisi"
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let surfaceTimeout: TimeInterval = 30

    func testTripActivityKeepsPrivacyAndOpensItsTripFromEachSurface() async {
        XCUIDevice.shared.press(.home)
        unlockIfNeeded()
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccountFixture(named: "Shell fixture account", balance: "0", in: app)
        createTripForToday(in: app)

        try? await Task.sleep(for: .seconds(3))
        XCUIDevice.shared.press(.home)
        let island = activity(containing: "Day 1")
        XCTAssertTrue(island.waitForExistence(timeout: surfaceTimeout), "The started activity must show the trip.")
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
        try? await Task.sleep(for: .seconds(3))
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
        Thread.sleep(forTimeInterval: 1)
        device.perform(NSSelectorFromString("pressLockButton"))
        XCTAssertTrue(springboard.wait(for: .runningForeground, timeout: shellTimeout))
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Always Allow", "Allow"]))
            .firstMatch
        if allow.waitForExistence(timeout: 2) { allow.tap() }
    }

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
