import XCTest

/// Real local reporting preferences and dated manual observations, without provider calls.
@MainActor
final class NativeCurrencyTests: XCTestCase {
    func testReportingChoiceAndManualRateSurviveRelaunchWithoutChangingOriginalBalance() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Original euro account")
        let amount = app.textFields["native.setup.opening"]
        amount.tap(); amount.typeText("100")
        let saveAccount = app.buttons["native.setup.save"]
        let accountReady = await waitForNativeAction(saveAccount, in: app)
        XCTAssertTrue(accountReady)
        saveAccount.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let currency = app.shellElement("native.settings.reportingCurrency")
        for _ in 0..<4 {
            if currency.exists && currency.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(currency.waitForExistence(timeout: shellTimeout))
        guard currency.exists else { return }
        XCTAssertTrue(waitForShell(currency, property: "value", equals: "EUR"))
        currency.tap()
        app.buttons["native.settings.reportingCurrency.USD"].tap()
        XCTAssertTrue(waitForShell(currency, property: "value", equals: "USD"))
        app.buttons["native.settings.addManualRate"].tap()
        XCTAssertTrue(app.shellElement("native.settings.manualRate.source").waitForExistence(timeout: shellTimeout))
        let manualRateHierarchy = app.debugDescription
        print("Manual rate before source selection (isolated synthetic store):\n" + manualRateHierarchy)
        let sourceHierarchy = XCTAttachment(string: manualRateHierarchy)
        sourceHierarchy.name = "Manual rate before source selection"
        sourceHierarchy.lifetime = .keepAlways
        add(sourceHierarchy)
        let sourceScreen = XCTAttachment(screenshot: app.screenshot())
        sourceScreen.name = "Rendered manual rate before source selection"
        sourceScreen.lifetime = .keepAlways
        add(sourceScreen)
        app.shellElement("native.settings.manualRate.source").tap()
        app.buttons["native.settings.manualRate.source.EUR"].tap()
        app.shellElement("native.settings.manualRate.destination").tap()
        app.buttons["native.settings.manualRate.destination.USD"].tap()
        let rate = app.textFields["native.settings.manualRate.value"]
        rate.tap(); rate.typeText("1.25")
        let saveRate = app.buttons["native.settings.manualRate.save"]
        let rateReady = await waitForNativeAction(saveRate, in: app)
        XCTAssertTrue(rateReady)
        saveRate.tap()
        XCTAssertTrue(app.shellElement("native.settings.manualRate.value").waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        for _ in 0..<4 {
            if currency.exists && currency.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(waitForShell(currency, property: "value", equals: "USD"))
        let retained = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.settings.manualRate.active.")
        )
        .firstMatch
        if !retained.isHittable { app.swipeUp() }
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("1 EUR = 1.25 USD"))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Accepted reporting currency and retained manual rate"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.shellElement("shell.sheet.close").tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.label.contains("100.00"))
        XCTAssertTrue(account.label.contains("EUR"))
    }
}
