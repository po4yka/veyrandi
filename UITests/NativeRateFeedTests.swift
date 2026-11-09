import Foundation
import XCTest

/// A central-bank feed is off until the person accepts what the bank sees; the test store reads fixed rates.
extension NativeEntryTests {
    func testARateFeedTurnsOnOnlyAfterItsDisclosureAndOffDropsItsRates() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createFirstAccount(app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("currency", in: app)
        let feedRow = app.buttons["native.settings.rateFeed"]
        for _ in 0..<4 where !(feedRow.exists && feedRow.isHittable) { app.swipeUp() }
        XCTAssertTrue(feedRow.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(feedRow.label.contains("Off"), "No feed is on by default: \(feedRow.label)")
        feedRow.tap()

        let ecb = app.buttons["native.settings.rateFeed.ecb"]
        XCTAssertTrue(ecb.waitForExistence(timeout: shellTimeout))
        ecb.tap()
        let confirm = app.buttons["native.settings.rateFeed.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout), "The disclosure comes before the feed.")
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "www.ecb.europa.eu")).firstMatch
                .exists, "The disclosure names the bank host.")
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "No accounts, records or amounts"))
                .firstMatch.exists)
        attachFeedScreen("Rate feed disclosure", app: app)
        confirm.tap()

        let count = app.shellElement("native.settings.rateFeed.count")
        XCTAssertTrue(count.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(count.label.contains("2"), count.label)
        XCTAssertTrue(app.shellElement("native.settings.rateFeed.updated").exists)
        attachFeedScreen("ECB rate feed on", app: app)
        let attribution = app.descendants(matching: .any)["native.settings.rateFeed.attribution"]
        XCTAssertTrue(attribution.waitForExistence(timeout: shellTimeout), "The ECB attribution shows.")
        XCTAssertTrue(ecb.isSelected)

        app.buttons["native.settings.rateFeed.off"].tap()
        XCTAssertTrue(count.waitForNonExistence(timeout: shellTimeout), "Off drops the feed and its rates.")
        XCTAssertFalse(attribution.exists)
    }

    private func attachFeedScreen(_ name: String, app: XCUIApplication) {
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
    }
}
