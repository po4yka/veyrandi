import XCTest

@MainActor
final class NativeSystemLabelContrastTests: XCTestCase {
    func testLightSystemLabelsKeepTheVeilContrast() async throws {
        try await systemLabels(.light, name: "Light")
    }

    func testDarkSystemLabelsKeepTheVeilContrast() async throws {
        try await systemLabels(.dark, name: "Dark")
    }

    private func systemLabels(_ appearance: XCUIDevice.Appearance, name: String) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(appearance)
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-auth", "authenticated", "-native-test-ai",
                "ready",
            ])
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        let account = app.textFields["native.setup.account"]
        let opening = app.textFields["native.setup.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        let canvas = try await waitForShellCanvas(in: account, appearance: appearance)
        XCTAssertTrue(canvas, "Measure the requested canvas, not the requested OS setting alone.")
        let setup = app.collectionViews.firstMatch
        var readings = try [account, opening].map { field in
            let row = setup.cells.containing(.textField, identifier: field.identifier).firstMatch
            let pixels = try XCTUnwrap(row.screenshot().image.cgImage)
            return ("label of \(field.identifier)", try NativeExactValuePixels.veilContrast(pixels))
        }
        let zero = try XCTUnwrap(opening.screenshot().image.cgImage)
        readings.append(
            ("placeholder of \(opening.identifier)", try NativeExactValuePixels.leadingGlyphContrast(zero)))
        keep(
            XCTAttachment(string: readings.map { "\($0.1):1 \($0.0)" }.joined(separator: "\n")),
            name: "\(name) setup field contrast")
        for (text, ratio) in readings {
            XCTAssertGreaterThanOrEqual(ratio, 4.5, "The \(text) has \(ratio):1 on the veil; the floor is 4.5:1.")
        }
        keep(XCTAttachment(screenshot: app.screenshot()), name: "\(name) setup form")
        NativeExactValuePixels.assertVeilTextContrast(
            in: setup, app: app, name: "\(name) setup form")
        account.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        account.typeText("Contrast account")
        XCTAssertTrue(waitForValue("Contrast account", of: account))
        guard await typeSetupOpening("0", in: app) else { return }
        let ready = await waitForNativeSetupAction("native.setup.save", in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        for page in ["appearance", "interface", "aiAnalysis"] {
            openSettingsPage(page, in: app)
            let form = app.collectionViews["native.settings.page.\(page)"]
            XCTAssertTrue(form.waitForExistence(timeout: shellTimeout))
            if page == "aiAnalysis" {
                let limit = app.buttons["native.ai.limit"]
                showCoreControl(limit, in: app)
                let window = app.windows.firstMatch.frame
                for _ in 0..<4 where limit.frame.midY > window.minY + window.height * 0.6 {
                    let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                    start.press(
                        forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -window.height * 0.2)),
                        withVelocity: .slow, thenHoldForDuration: 0.3)
                }
                let still = StillFrame()
                let settled = NSPredicate { _, _ in MainActor.assumeIsolated { still.repeats(limit.frame) } }
                _ = await XCTWaiter.fulfillment(
                    of: [XCTNSPredicateExpectation(predicate: settled, object: nil)], timeout: shellTimeout)
                XCTAssertTrue(limit.isHittable, "The monthly limit row must be on screen to measure its value.")
            }
            keep(XCTAttachment(screenshot: app.screenshot()), name: "\(name) \(page) settings")
            NativeExactValuePixels.assertVeilTextContrast(in: form, app: app, name: "\(name) \(page) settings")
            returnToSettingsRoot(in: app)
        }
    }

    private func keep(_ attachment: XCTAttachment, name: String) {
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

@MainActor
private final class StillFrame {
    private var last: CGRect?

    func repeats(_ frame: CGRect) -> Bool {
        defer { last = frame }
        return last == frame
    }
}
