import CoreGraphics
import UIKit
import XCTest

/// Checks static toolbar rendering in each system appearance, including the native bordered-prominent style.
@MainActor
final class ShellAddInkTests: XCTestCase {
    func testAddInkInLightAppearance() async throws {
        try await assertNativeInk(dark: false)
    }

    func testAddInkInDarkAppearance() async throws {
        try await assertNativeInk(dark: true)
    }

    private func assertNativeInk(dark: Bool) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer {
            systemAppearance.restore()
            restoreShellPortrait()
        }
        restoreShellPortrait()
        let appearance: XCUIDevice.Appearance = dark ? .dark : .light
        try systemAppearance.set(appearance)
        let app = await launchAcceptedShell(ShellLaunch.english)
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
        selectShellRoot(.overview, in: app)
        let ready = try await waitForShellCanvas(
            in: app.shellElement("native.accounts"), appearance: appearance)
        let mode = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        mode.name = "Native Add canvas · \(dark ? "dark" : "light")"
        mode.lifetime = .keepAlways
        self.add(mode)
        XCTAssertTrue(ready, "The actual Overview canvas must use the requested appearance before the ink check.")
        let add = app.shellElement("shell.toolbar.add")
        XCTAssertTrue(add.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(add.isHittable)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(add.frame))
        XCTAssertEqual(add.label, "Add")

        let screen = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screen.name = "Native Add ink · \(dark ? "dark" : "light") · full screen"
        screen.lifetime = .keepAlways
        self.add(screen)
        let screenshot = add.screenshot()
        let button = XCTAttachment(screenshot: screenshot)
        button.name = "Native Add ink · \(dark ? "dark" : "light") · button"
        button.lifetime = .keepAlways
        self.add(button)
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let counts = try inkCounts(in: image)
        let expected = dark ? counts.dark : counts.white
        let opposite = dark ? counts.white : counts.dark
        XCTAssertGreaterThanOrEqual(expected, 12, "The native Add content must render the selected tint ink.")
        XCTAssertLessThan(expected, counts.total / 2, "Matching pixels must be glyphs, not the button background.")
        XCTAssertEqual(opposite, 0, "The native Add content must not render the other appearance's ink.")
    }

    func testEntryMethodInkInDarkAppearance() async throws {
        try await assertEntryMethodInk(dark: true)
    }

    func testEntryMethodInkInLightAppearance() async throws {
        try await assertEntryMethodInk(dark: false)
    }

    private func assertEntryMethodInk(dark: Bool) async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("appearance", in: app)
        let mode = app.shellElement("native.settings.appearanceMode")
        showCoreControl(mode, in: app); mode.tap()
        let label = dark ? "Dark" : "Light"
        app.buttons[label].firstMatch.tap()
        XCTAssertTrue(waitForShell(mode, property: "value", equals: label))
        closeShellSheet(in: app)
        assertInputMethodInk(in: app, dark: dark)
    }

    private func assertInputMethodInk(in app: XCUIApplication, dark: Bool) {
        openShellSheet(from: "shell.toolbar.add", in: app)
        let manual = app.shellElement("native.entry.manual")
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout)); manual.tap()
        let method = app.buttons["Choose method"].firstMatch
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(method.isHittable)
        let screenshot = method.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "Entry method ink \(dark ? "dark" : "light")"
        attachment.lifetime = .keepAlways; add(attachment)
        do {
            let image = try XCTUnwrap(screenshot.image.cgImage)
            let counts = try inkCounts(in: image)
            let expected = dark ? counts.dark : counts.white
            let opposite = dark ? counts.white : counts.dark
            XCTAssertGreaterThanOrEqual(expected, 12, "The entry method glyph must use the selected on-tint ink.")
            XCTAssertEqual(opposite, 0, "The entry method glyph must not use the other appearance's ink.")
        } catch { XCTFail("Could not read actual input-method ink: \(error)") }
    }

    /// The central half excludes the rounded boundary, glare, and shadow. It intersects the compact plus/text
    /// content and the regular-width plus. Colors come from the selected ShellTintInk asset, not a reference image.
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
                // Native white ink measured 249/255/255 (6.82:1 on the Slate light tint); eight levels cover that
                // vibrancy and rounding. The same bound also rejects native white ink in dark appearance.
                if matches(bytes, at: index, rgb: [255, 255, 255], tolerance: 8) { white += 1 }
                // The dark on-tint ink #0A1723 of the default palette in docs/design/color-tokens.json.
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
