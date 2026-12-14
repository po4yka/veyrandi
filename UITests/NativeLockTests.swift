import CoreGraphics
import UIKit
import XCTest

@MainActor
final class NativeLockTests: XCTestCase {
    func testHiddenPopulatedAccountsAndTransactionsDoNotSpeakAmountsOrDirection() async throws {
        let app = launchLock(result: "authenticated", enabled: false)
        await createAccount(app)
        app.shellElement("shell.toolbar.add").tap()
        XCTAssertTrue(app.shellElement("native.entry.manual").waitForExistence(timeout: shellTimeout))
        app.shellElement("native.entry.manual").tap()
        app.shellElement("native.entry.account").tap()
        app.buttons["Safe account · EUR"].tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        amount.tap(); amount.typeText("12.50")
        let inputDone = app.buttons["native.entry.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        let doneReady = await waitForNativeAction(inputDone, in: app)
        XCTAssertTrue(doneReady)
        guard doneReady else { return }
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        let detailsGroup = app.shellElement("native.entry.details")
        showCoreControl(detailsGroup, in: app)
        detailsGroup.tap()
        let note = app.textFields["native.entry.note"]
        showCoreControl(note, in: app, completeFrame: true)
        note.tap(); note.typeText("Private receipt 12.50 EUR")
        let save = app.buttons["native.entry.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("native.entry.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.entry.done"].tap()
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        setShellSwitch(app.shellElement("shell.settings.amounts"), to: "1")
        app.shellElement("shell.sheet.close").tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("Amounts are hidden"))
        XCTAssertFalse(account.label.contains("987.50"))
        account.tap()
        XCTAssertTrue(app.shellElement("native.account.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "1,000.00")).firstMatch.exists)
        selectShellRoot(.transactions, in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(row.label.contains("Amounts are hidden"))
        XCTAssertFalse(row.label.contains("12.50"), "Hidden notes cannot expose the original amount.")
        XCTAssertFalse(row.label.contains("Expense"), "Hidden data cannot disclose the accepted direction.")
        row.tap()
        XCTAssertTrue(app.shellElement("native.transaction.detail").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "12.50")).firstMatch.exists)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Populated hidden transaction detail"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        try app.performAccessibilityAudit(for: [.elementDetection, .hitRegion, .sufficientElementDescription, .trait])
    }

    func testDarkUnlockUsesTheDarkOnTintInk() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        let app = launchLock(result: "unavailable", enabled: true)
        let title = app.shellText("native.lock.title")
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
        try systemAppearance.set(.dark, returningTo: app)
        let canvasReady = try await waitForShellCanvas(in: title, appearance: .dark)
        XCTAssertTrue(canvasReady)
        let button = app.shellElement("native.lock.unlock")
        XCTAssertTrue(button.isHittable)
        let screenshot = button.screenshot()
        let capture = XCTAttachment(screenshot: screenshot)
        capture.name = "Native Slate dark Unlock ink"
        capture.lifetime = .keepAlways
        add(capture)
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let counts = try inkCounts(in: image)
        XCTAssertGreaterThanOrEqual(
            counts.dark, 12,
            "Unlock must use the dark on-tint ink of docs/design/color-tokens.json (8.51:1), not white (2.13:1).")
        XCTAssertEqual(counts.white, 0)
    }

    func testLockGateInBothLanguagesAndAppearancesAtLargestTextSize() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        for language in [ShellLaunch.english, ShellLaunch.russian] {
            let app = launchShell(
                language + ShellLaunch.largestText
                    + [
                        "-native-test-store", UUID().uuidString, "-native-test-auth", "unavailable",
                        "-native-test-lock-enabled", "-native-test-biometry", "faceID",
                    ])
            let title = app.shellText("native.lock.title")
            XCTAssertTrue(title.waitForExistence(timeout: shellTimeout))
            app.shellElement("native.lock.unlock").tap()
            let status = app.shellText("native.lock.status")
            XCTAssertTrue(status.waitForExistence(timeout: shellTimeout))
            for appearance in [XCUIDevice.Appearance.light, .dark] {
                try systemAppearance.set(appearance, returningTo: app)
                let button = app.shellElement("native.lock.unlock")
                XCTAssertTrue(button.waitForExistence(timeout: shellTimeout))
                XCTAssertFalse(status.exists, "Actual background invalidates the previous authentication status.")
                button.tap()
                XCTAssertTrue(status.waitForExistence(timeout: shellTimeout))
                if !app.frame.contains(title.frame) { app.swipeDown() }
                let canvasReady = try await waitForShellCanvas(in: title, appearance: appearance)
                XCTAssertTrue(canvasReady)
                XCTAssertTrue(button.isHittable)
                XCTAssertGreaterThanOrEqual(button.frame.height, 44)
                XCTAssertTrue(app.frame.contains(button.frame), "The longest unlock name must fit at the largest size.")
                XCTAssertTrue(app.frame.contains(title.frame))
                let initial = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                initial.name = "Native lock \(language[1]) \(appearance) largest text initial"
                initial.lifetime = .keepAlways
                add(initial)
                if !app.frame.contains(status.frame) { app.swipeUp() }
                XCTAssertTrue(app.frame.contains(status.frame))
                try assertRenderedShellText(
                    status, iconFrame: nil, equals: status.label,
                    language: language == ShellLaunch.russian ? "ru-RU" : "en-US",
                    appearance: appearance, viewport: app.frame)
                XCTAssertFalse(app.shellElement("native.setup.currency").exists)
                let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                attachment.name = "Native lock \(language[1]) \(appearance) largest text complete recovery"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            app.terminate()
        }
    }

    func testCancelledFailedAndUnavailableUnlockKeepTheGateAndHideTheSetup() {
        for result in ["cancelled", "failed", "unavailable"] {
            let app = launchLock(result: result, enabled: true)
            XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
            XCTAssertFalse(app.shellElement("native.setup.currency").exists)
            app.shellElement("native.lock.unlock").tap()
            XCTAssertTrue(app.shellElement("native.lock.status").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.shellElement("native.lock.unlock").isHittable)
            XCTAssertFalse(app.shellElement("native.setup.currency").exists)
            app.terminate()
        }
    }

    func testBackgroundLockKeepsTheUnsavedFirstAccountFields() async throws {
        let app = launchLock(result: "authenticated", enabled: true)
        unlock(app)
        beginAccount(app)
        let name = app.shellElement("native.setup.account")
        let amount = app.shellElement("native.setup.opening")
        name.tap()
        name.typeText("Unsaved reserve")
        guard await prepareNativeSetupControl(amount, before: "native.setup.save", in: app) else { return }
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.typeText("123.45")
        XCTAssertEqual(amount.value as? String, "123.45")
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(name.exists)
        XCTAssertFalse(amount.exists)
        try app.performAccessibilityAudit(for: [.elementDetection, .hitRegion, .sufficientElementDescription, .trait])
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        if !wasEnabled { try voiceOver.enable() }
        let reading = Result { try (0..<4).map { _ in try voiceOver.moveForward().utterance }.joined(separator: "\n") }
        if !wasEnabled { try voiceOver.disable() }
        let spoken = try reading.get()
        let attachment = XCTAttachment(string: spoken)
        attachment.name = "Locked draft VoiceOver speech"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertTrue(spoken.contains("Unlock"))
        XCTAssertFalse(spoken.contains("Unsaved reserve"))
        XCTAssertFalse(spoken.contains("123.45"))
        unlock(app)
        XCTAssertEqual(name.value as? String, "Unsaved reserve")
        XCTAssertEqual(amount.value as? String, "123.45")
    }

    func testBackgroundUnlockRestoresTheIntendedAnalyticsRoute() async {
        let app = launchLock(result: "authenticated", enabled: true)
        unlock(app)
        await createAccountFixture(named: "Safe account", balance: "1000", in: app)
        selectShellRoot(.analytics, in: app)
        app.shellElement("shell.toolbar.askAI").tap()
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.analysis.scope").exists)
        unlock(app)
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
    }

    func testAuthenticatedPreferencePersistsAndLockCoversTheSettingsSheet() async {
        let app = launchLock(result: "authenticated", enabled: false)
        await createAccount(app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        let preference = app.shellElement("native.settings.lock")
        XCTAssertTrue(preference.waitForExistence(timeout: shellTimeout))
        let noLock = app.staticTexts["The app opens without authentication."]
        let lock = app.staticTexts[
            "Restarting the app always locks it. System authentication restores your page and draft."]
        XCTAssertTrue(noLock.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(lock.exists)
        setShellSwitch(preference, to: "1")
        XCTAssertTrue(lock.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(noLock.exists)
        XCTAssertTrue(waitForShell(preference, property: "value", equals: "1"))
        let lockNow = app.shellElement("native.settings.lockNow")
        XCTAssertTrue(lockNow.waitForExistence(timeout: shellTimeout))
        lockNow.tap()
        XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("shell.sheet.close").exists)
        unlock(app)
        XCTAssertTrue(app.shellElement("shell.sheet.close").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(waitForShell(preference, property: "value", equals: "1"))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.shellElement("native.lock.title").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("shell.toolbar.avatar").exists)
        unlock(app)
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        setShellSwitch(preference, to: "0")
        XCTAssertTrue(noLock.waitForExistence(timeout: shellTimeout))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.lock.title").exists)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("privacy", in: app)
        XCTAssertTrue(waitForShell(preference, property: "value", equals: "0"))
        XCTAssertTrue(noLock.exists)
        XCTAssertFalse(lock.exists)
    }

    func launchLock(result: String, enabled: Bool) -> XCUIApplication {
        var args = ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-auth", result]
        if enabled { args.append("-native-test-lock-enabled") }
        return launchShell(args)
    }

    func unlock(_ app: XCUIApplication) {
        let unlock = app.shellElement("native.lock.unlock")
        XCTAssertTrue(unlock.waitForExistence(timeout: shellTimeout))
        unlock.tap()
        XCTAssertTrue(unlock.waitForNonExistence(timeout: shellTimeout))
    }

    func beginAccount(_ app: XCUIApplication) {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        XCTAssertTrue(app.shellElement("native.setup.account").waitForExistence(timeout: shellTimeout))
    }

    func createAccount(_ app: XCUIApplication) async {
        beginAccount(app)
        let name = app.shellElement("native.setup.account")
        name.tap()
        name.typeText("Safe account")
        let amount = app.shellElement("native.setup.opening")
        guard await prepareNativeSetupControl(amount, before: "native.setup.save", in: app) else { return }
        amount.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        amount.typeText("1000")
        XCTAssertEqual(amount.value as? String, "1000")
        let save = app.shellElement("native.setup.save")
        if !save.isHittable { app.swipeUp() }
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
    }
    private func inkCounts(in image: CGImage) throws -> (white: Int, dark: Int, total: Int) {
        let width = image.width
        let height = image.height
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(
                CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        var white = 0
        var dark = 0
        var total = 0
        for row in (height / 4)..<(height - height / 4) {
            for column in (width / 4)..<(width - width / 4) {
                let index = (row * width + column) * 4
                XCTAssertEqual(bytes[index + 3], 255, "The native content pixels must be opaque.")
                if matches(bytes, at: index, rgb: [255, 255, 255], tolerance: 8) { white += 1 }
                if matches(bytes, at: index, rgb: [10, 23, 35], tolerance: 2) { dark += 1 }
                total += 1
            }
        }
        return (white, dark, total)
    }

    private func matches(_ bytes: [UInt8], at index: Int, rgb: [Int], tolerance: Int) -> Bool {
        (0..<3).allSatisfy { abs(Int(bytes[index + $0]) - rgb[$0]) <= tolerance }
    }
}
