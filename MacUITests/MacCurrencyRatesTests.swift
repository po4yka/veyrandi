import XCTest

final class MacCurrencyRatesTests: XCTestCase {
    @MainActor
    func testARateFeedStartsOnlyAfterItsDisclosure() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VEYRANDI_MAC_TEST_BOOK"] = UUID().uuidString
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ApplePersistenceIgnoreState", "YES",
            "-native-test-store",
        ]
        app.launch()
        app.activate()
        XCTAssertTrue(app.textFields["accountName"].waitForExistence(timeout: 12))
        app.menuBars.menuBarItems["Veyrandi"].click()
        app.menuBars.menuItems["Settings…"].click()
        let rates = app.buttons["Currencies and rates"]
        XCTAssertTrue(rates.waitForExistence(timeout: 5))
        rates.click()
        let feed = app.popUpButtons["rateFeed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 5))
        XCTAssertEqual(feed.value as? String, "Off")
        let settings = app.windows.containing(.popUpButton, identifier: "rateFeed").firstMatch
        XCTAssertTrue(settings.exists)
        let title = "Reporting currency"
        let heading = NSPredicate(format: "label == %@ OR value == %@ OR title == %@", title, title, title)
        XCTAssertFalse(settings.descendants(matching: .any).matching(heading).firstMatch.exists)
        feed.click()
        feed.menuItems["European Central Bank (EUR)"].click()
        let turnOn = app.sheets.buttons["Turn on"]
        XCTAssertTrue(turnOn.waitForExistence(timeout: 5))
        let disclosure = NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", "ecb.europa.eu", "ecb.europa.eu")
        XCTAssertTrue(app.sheets.staticTexts.matching(disclosure).firstMatch.exists)
        XCTAssertFalse(app.buttons["Update now"].exists)
        turnOn.click()
        XCTAssertTrue(app.buttons["Update now"].waitForExistence(timeout: 5))
        XCTAssertEqual(feed.value as? String, "European Central Bank (EUR)")
        let shot = XCTAttachment(screenshot: settings.screenshot())
        shot.name = "Mac currency and rates"
        shot.lifetime = .keepAlways
        add(shot)
        feed.click()
        feed.menuItems["Off"].click()
        XCTAssertTrue(app.buttons["Update now"].waitForNonExistence(timeout: 5))
    }
}
