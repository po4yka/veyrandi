import UIKit
import XCTest

@MainActor
final class NativeLifeTimeBaseTests: XCTestCase {
    private func arguments(_ extra: [String]) -> [String] {
        ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"] + extra
    }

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

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func text(_ value: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    private func reveal(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let target = element(identifier, in: app)
        lifeReveal(target, in: app, inSheet: true)
        XCTAssertTrue(target.waitForExistence(timeout: shellTimeout), "\(identifier) must exist.")
        return target
    }

    private func attach(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func checkPurchase(_ price: String, in app: XCUIApplication) {
        openPlanningLink("native.purchases.open", page: "native.purchases.check", in: app)
        let check = app.buttons["native.purchases.check"]
        lifeReveal(check, in: app)
        check.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        lifeType("Synthetic purchase", into: app.textFields["native.purchases.check.name"], in: app)
        lifeType(price, into: app.textFields["native.purchases.check.price"], in: app)
    }

    func testTheDefaultBaseIsAllHours() {
        let app = launchShell(arguments(["-native-test-life-profile", "DE", "1990"]))
        openLongevity(in: app)
        let base = reveal("native.longevity.base", in: app)
        XCTAssertTrue(base.label.contains("All hours") || (base.value as? String)?.contains("All hours") == true)
        XCTAssertFalse(element("native.longevity.base.hours", in: app).exists, "All hours show no survey line.")
        XCTAssertFalse(element("native.longevity.base.source", in: app).exists, "All hours name no survey.")
    }

    func testAWakingShareNamesItsBaseAndItsSurvey() {
        let app = launchShell(
            arguments([
                "-native-test-pay-rate", "20", "EUR", "-native-test-life-profile", "DE", "1990",
                "-native-test-life-base", "wakingHours",
            ]))
        checkPurchase("87660", in: app)
        let share = element("native.lifeShare", in: app)
        XCTAssertTrue(share.waitForExistence(timeout: shellTimeout), "A large cost must show its life-time share.")
        XCTAssertTrue(share.label.contains("Share of remaining waking time"), share.label)
        attach("Purchase check with the waking share", app: app)
        app.terminate()
        let page = launchShell(
            arguments(["-native-test-life-profile", "DE", "1990", "-native-test-life-base", "wakingHours"]))
        openLongevity(in: page)
        let source = reveal("native.longevity.base.source", in: page)
        let survey = "Eurostat time-use survey 2020, average for all residents of Germany"
        XCTAssertTrue(source.label.contains(survey), source.label)
        XCTAssertTrue(element("native.longevity.base.hours", in: page).exists, "The waking base shows its hours.")
        attach("Waking base with the survey", app: page)
    }

    func testACountryWithoutDataUsesTheEstimate() {
        let app = launchShell(
            arguments(["-native-test-life-profile", "JP", "1990", "-native-test-life-base", "wakingHours"]))
        openLongevity(in: app)
        let source = reveal("native.longevity.base.source", in: app)
        XCTAssertTrue(source.label.contains("Estimate: median of 11 European countries"), source.label)
        attach("Waking base with the estimate", app: app)
    }

    func testAPersonYoungerThanFifteenSeesWhyTheBaseIsUnavailable() {
        let app = launchShell(
            arguments(["-native-test-life-profile", "DE", "2012", "-native-test-life-base", "wakingHours"]))
        openLongevity(in: app)
        let reason = reveal("native.longevity.base.unavailable", in: app)
        XCTAssertTrue(reason.label.contains("The survey starts at age 15"), reason.label)
        XCTAssertFalse(element("native.longevity.base.source", in: app).exists, "No survey applies under 15.")
        attach("Waking base under 15", app: app)
    }

    func testHiddenAmountsHideThePersonalSleep() {
        let app = launchShell(
            arguments([
                "-native-test-life-profile", "DE", "1990", "-native-test-life-base", "wakingHours",
                "-native-test-life-sleep", "7",
            ]))
        let toggle = app.buttons["shell.toolbar.amounts"]
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout))
        toggle.tap()
        openLongevity(in: app)
        let source = reveal("native.longevity.base.source", in: app)
        let detail = "Your sleep from Apple Health, average of the last 30 nights"
        XCTAssertTrue(source.label.contains(detail), source.label)
        XCTAssertTrue(reveal("native.longevity.base", in: app).exists, "The base name stays visible.")
        XCTAssertFalse(element("native.longevity.base.hours", in: app).exists, "Hidden amounts hide the hours.")
        XCTAssertFalse(text("17 hr", in: app).exists, "Hidden amounts must not reveal the sleep.")
        attach("Personal sleep with hidden amounts", app: app)
    }

    func testAboutCreditsTheTimeUseSources() {
        let app = launchShell(arguments([]))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("about", in: app)
        let row = app.buttons["native.settings.about.timeUse"]
        lifeReveal(row, in: app, inSheet: true)
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout), "About must list the time-use data.")
        row.tap()
        let credit = element("native.settings.about.timeUse.text", in: app)
        XCTAssertTrue(credit.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(credit.label.contains("tus_20age") && credit.label.contains("Bureau of Labor Statistics"))
        XCTAssertTrue(credit.label.contains("Eurostat is not responsible"))
    }
}
