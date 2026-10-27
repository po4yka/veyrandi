import UIKit
import XCTest

/// Real local reporting preferences and dated manual observations, without provider calls.
@MainActor
final class NativeCurrencyTests: XCTestCase {
    func testReportingExplanationMeetsLightContrastFloor() async throws {
        try await assertExplanationContrast(
            "Reports use this currency. Records keep their original currency and amount.",
            page: "currency", name: "Reporting currency explanation")
    }

    func testDailyLoggingExplanationMeetsLightContrastFloor() async throws {
        try await assertExplanationContrast(
            "Daily logging uses generic text on this device. A pending request does not mean delivery.",
            page: "notifications", name: "Daily logging explanation")
    }

    func testReportingChoiceAndManualRateSurviveRelaunchWithoutChangingOriginalBalance() async throws {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Original euro account")
        let amount = app.textFields["native.setup.opening"]
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.typeText("100")
        let saveAccount = app.buttons["native.setup.save"]
        let accountReady = await waitForNativeAction(saveAccount, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(accountReady)
        saveAccount.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("currency", in: app)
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
        openSettingsPage("currency", in: app)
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
        let metadataRatios = try manualMetadataContrast(retained)
        app.shellElement("shell.sheet.close").tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.label.contains("100.00"))
        XCTAssertTrue(account.label.contains("EUR"))
        XCTAssertTrue(
            metadataRatios.count == 2 && metadataRatios.allSatisfy { $0 >= 4.5 },
            "Manual and the complete persisted date must each meet DESIGN.md 4.5:1: \(metadataRatios)")
    }

    private func manualMetadataContrast(_ row: XCUIElement) throws -> [Double] {
        let label = row.label
        let screenshot = row.screenshot()
        let spoken = XCTAttachment(string: label)
        spoken.name = "Original active manual-rate spoken facts"
        spoken.lifetime = .keepAlways
        add(spoken)
        let original = XCTAttachment(screenshot: screenshot)
        original.name = "Original active manual-rate row before OCR"
        original.lifetime = .keepAlways
        add(original)
        let parts = label.components(separatedBy: "Manual")
        XCTAssertEqual(parts.count, 2, "The active row must expose one Manual provenance label.")
        let suffix = try XCTUnwrap(parts.count == 2 ? parts.last : nil)
        let date = suffix.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",")))
        XCTAssertFalse(date.isEmpty, "The active row must expose its complete persisted date.")
        let image = try XCTUnwrap(screenshot.image.cgImage)
        var ratios: [Double] = []
        var readings: [String] = []
        for text in ["Manual", date] {
            let glyphs = try NativeExactValuePixels.exactValue(text, in: image)
            let capture = XCTAttachment(image: UIImage(cgImage: glyphs))
            capture.name = "Active manual-rate metadata exact glyphs: \(text)"
            capture.lifetime = .keepAlways
            add(capture)
            let ratio = try NativeExactValuePixels.contrast(glyphs)
            ratios.append(ratio)
            readings.append("\(text): \(ratio)")
        }
        let facts = XCTAttachment(string: readings.joined(separator: "\n"))
        facts.name = "Both active manual-rate metadata contrast readings"
        facts.lifetime = .keepAlways
        add(facts)
        return ratios
    }

    private func assertExplanationContrast(_ expected: String, page: String, name: String) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage(page, in: app)
        let caption = app.staticTexts[expected].firstMatch
        let viewport = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 130)
        for _ in 0..<12 {
            if caption.exists, viewport.contains(caption.frame) { break }
            let below = !caption.exists || caption.frame.midY > viewport.midY
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: below ? 0.65 : 0.35))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: below ? 0.35 : 0.65))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(caption.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(caption.label, expected)
        XCTAssertTrue(viewport.contains(caption.frame), "The complete explanation must fit clear of native chrome.")
        let light = try await waitForShellCanvas(in: caption, appearance: .light)
        XCTAssertTrue(light, "Measure the actual light caption surface.")
        let screenshot = caption.screenshot()
        let crop = XCTAttachment(screenshot: screenshot)
        crop.name = name + " original native pixels"; crop.lifetime = .keepAlways; add(crop)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name + " actual Settings screen"; screen.lifetime = .keepAlways; add(screen)
        let ratio = try NativeExactValuePixels.contrast(XCTUnwrap(screenshot.image.cgImage))
        let reading = XCTAttachment(
            string: "Actual native core-glyph contrast: \(ratio); floor: 4.5; "
                + "caption: \(caption.frame); window: \(app.windows.firstMatch.frame)\n" + app.debugDescription)
        reading.name = name + " native ratio and geometry"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Meaningful Settings explanations must meet DESIGN.md.")
    }
}
