import XCTest

@MainActor
final class NativeLongevityOutputsTests: XCTestCase {
    private func openLongevity(in app: XCUIApplication) {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let facts = app.shellElement("native.settings.personalFacts")
        for _ in 0..<8 { guard !(facts.exists && facts.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(facts.waitForExistence(timeout: shellTimeout), "Privacy must offer Personal facts.")
        facts.tap()
        let row = app.shellElement("native.personalFacts.longevity")
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "Personal facts must offer the life-time estimate.")
        row.tap()
        XCTAssertTrue(app.shellElement("native.longevity").waitForExistence(timeout: shellTimeout))
    }

    private func toggle(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let toggle = app.switches[identifier]
        lifeReveal(toggle, in: app, inSheet: true)
        return toggle
    }

    private func flip(_ toggle: XCUIElement) {
        let inner = toggle.switches.firstMatch
        if inner.exists { inner.tap() } else { toggle.tap() }
    }

    private func isOn(_ toggle: XCUIElement) -> Bool { (toggle.value as? String) == "1" }

    private func attach(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testEachOutputHasItsOwnOptInThatStartsOff() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-life-profile", "US",
                "1990",
            ])
        openLongevity(in: app)
        let widget = toggle("native.longevity.widget", in: app)
        XCTAssertTrue(widget.waitForExistence(timeout: shellTimeout), "A profile must offer the widget switch.")
        let reminder = toggle("native.longevity.reminder", in: app)
        XCTAssertFalse(isOn(widget), "The widget starts off.")
        XCTAssertFalse(isOn(reminder), "The reminder starts off.")
        let disclosure = app.descendants(matching: .any)
            .matching(identifier: "native.longevity.outputs.disclosure").firstMatch
        lifeReveal(disclosure, in: app, inSheet: true)
        XCTAssertTrue(disclosure.label.contains("Lock Screen"), disclosure.label)
        XCTAssertTrue(disclosure.label.contains("paired device"), disclosure.label)
        XCTAssertFalse(app.buttons["native.longevity.reminder.day"].exists)
        attach("Outputs off", app: app)

        flip(widget)
        XCTAssertTrue(pollUntil(timeout: shellTimeout) { self.isOn(widget) } == .completed, "The widget turns on.")
        XCTAssertFalse(isOn(reminder), "The widget switch leaves the reminder off.")

        flip(toggle("native.longevity.reminder", in: app))
        let day = app.descendants(matching: .any).matching(identifier: "native.longevity.reminder.day").firstMatch
        lifeReveal(day, in: app, inSheet: true)
        XCTAssertTrue(day.waitForExistence(timeout: shellTimeout), "A reminder shows its weekly schedule.")
        let time = app.descendants(matching: .any).matching(identifier: "native.longevity.reminder.time").firstMatch
        lifeReveal(time, in: app, inSheet: true)
        XCTAssertTrue(time.waitForExistence(timeout: shellTimeout), "A reminder shows its time.")
        XCTAssertTrue(time.isHittable, "The reminder time must be accessible on screen.")
        attach("Both outputs on", app: app)

        flip(toggle("native.longevity.reminder", in: app))
        XCTAssertTrue(day.waitForNonExistence(timeout: shellTimeout), "The reminder turns off.")
        XCTAssertTrue(time.waitForNonExistence(timeout: shellTimeout), "Turning off the reminder removes its time.")
        XCTAssertTrue(isOn(toggle("native.longevity.widget", in: app)), "Turning off the reminder keeps the widget.")

        let delete = app.buttons["native.longevity.delete"]
        lifeReveal(delete, in: app, inSheet: true)
        delete.tap()
        let confirm = app.buttons.matching(identifier: "native.longevity.delete.confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        XCTAssertTrue(app.switches["native.longevity.widget"].waitForNonExistence(timeout: shellTimeout))
        lifeCountry("US", in: app)
        let field = app.textFields["native.longevity.birthYear"]
        lifeType("1985", into: field, in: app)
        let save = app.buttons["native.longevity.save"]
        lifeReveal(save, in: app, inSheet: true)
        save.tap()
        let again = toggle("native.longevity.widget", in: app)
        XCTAssertTrue(again.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(isOn(again), "A new profile leaves the widget off.")
        XCTAssertFalse(isOn(toggle("native.longevity.reminder", in: app)), "A new profile leaves the reminder off.")
    }
}
