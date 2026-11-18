import CoreGraphics
import UIKit
import XCTest

@MainActor
final class NativeFinancialCaptionContrastTests: XCTestCase {
    func testOverviewRegularCaptionsMeetLightContrastFloor() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app)
        let report = app.shellElement("summary.difference")
        show(report, in: app)
        XCTAssertTrue(report.label.contains("No records"), "Use the empty report with one caption then one hero.")
        try assertContrast(RegularCaptionPixels.line(image(report), index: 0), name: "Overview Difference caption")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        show(row, in: app)
        XCTAssertTrue(row.label.contains("EUR") && row.label.contains("€500.00"))
        // The row starts with the monogram tile (36 pt and a 12 pt gap); it is not the caption, so the crop
        // starts after it and isolates the caption glyphs on the card.
        let rowPixels = try image(row)
        let monogram = Int((48 * Double(rowPixels.width) / row.frame.width).rounded(.up))
        try assertContrast(
            RegularCaptionPixels.line(rowPixels, index: 1, widthFraction: 0.48, leading: monogram),
            name: "Overview account ISO currency caption")
        let date = app.shellElement("native.account.balanceDate")
        show(date, in: app)
        XCTAssertTrue(date.label.contains("Balance as of"))
        let datePixels = try image(date)
        keepScreen(app, name: "Overview matched balance-date full app")
        let geometry = XCTAttachment(
            string: "date: \(date.frame); app: \(app.frame); "
                + "nav: \(app.navigationBars.allElementsBoundByIndex.map(\.frame)); "
                + "tabs: \(app.tabBars.allElementsBoundByIndex.map(\.frame))\n\(app.debugDescription)")
        geometry.name = "Overview matched balance-date geometry"; geometry.lifetime = .keepAlways; add(geometry)
        try assertContrast(datePixels, name: "Overview balance-date footer")
        keepScreen(app, name: "Overview regular captions light")
    }

    /// Diagnostic first: no Capital semantic-role change is credited until this actual leaf gate runs.
    func testCapitalDebtRegularValuesMeetLightContrastFloor() async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createAccount(app)
        app.shellRootControl(.capital).tap()
        let create = revealRootMoreItem("native.debt.new", in: app)
        create.tap()
        let name = app.textFields["native.debt.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Contrast loan")
        app.shellElement("native.debt.direction").tap(); app.buttons["Money I owe"].firstMatch.tap()
        app.shellElement("native.debt.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.debt.accrual").tap(); app.buttons["Interest-free"].firstMatch.tap()
        let principal = app.textFields["native.debt.principal"]
        principal.tap(); principal.typeText("100")
        let save = app.buttons["native.debt.save"]
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.debt.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.debt.done"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.debt.row."))
            .firstMatch
        lifeReveal(row, in: app)
        show(row, in: app); row.tap()
        let identifier = "native.debt.remaining", expected = "€100.00"
        let value = app.shellElement(identifier)
        show(value, in: app)
        XCTAssertTrue((value.label + " " + (value.value as? String ?? "")).contains(expected))
        let pixels = try image(value)
        let glyphs = try NativeExactValuePixels.exactValue(expected, in: pixels)
        try assertContrast(glyphs, name: identifier + " exact readonly value")
        // A zero figure is a default and prints no row: the other amount rows of this debt do not exist.
        for zero in ["native.debt.interest", "native.debt.fees", "native.debt.credit"] {
            XCTAssertFalse(app.shellElement(zero).exists, zero)
        }
        keepScreen(app, name: "Capital debt regular values light")
    }

    private func image(_ element: XCUIElement) throws -> CGImage {
        try XCTUnwrap(element.screenshot().image.cgImage)
    }

    private func assertContrast(_ pixels: CGImage, name: String) throws {
        let capture = XCTAttachment(image: UIImage(cgImage: pixels))
        capture.name = name; capture.lifetime = .keepAlways; add(capture)
        let ratio = try RegularCaptionPixels.contrast(pixels)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Actual regular glyph pixels must meet DESIGN.md.")
    }

    private func keepScreen(_ app: XCUIApplication, name: String) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = name; capture.lifetime = .keepAlways; add(capture)
    }

    private func show(_ element: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch.frame
        let navigation = app.visibleNavigationBarBottom(), tabs = app.tabBars.firstMatch
        XCTAssertTrue(
            app.navigationBars.firstMatch.exists && navigation != nil && tabs.exists,
            "A visible navigation bar must bound the caption: \(app.navigationBarFacts)")
        // Measure clear of the native glass transition, not only inside the window.
        let top = max(window.minY + 100, (navigation ?? window.maxY) + 44)
        let bottom = min(window.maxY - 100, tabs.frame.minY - 44)
        let visible = CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
        for _ in 0..<16 {
            if element.exists && visible.contains(element.frame) { break }
            guard element.exists else { app.swipeUp(); continue }
            let moveDown = element.frame.minY < visible.minY
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: moveDown ? 120 : -120)))
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(visible.contains(element.frame), "Measure the complete glyphs clear of native glass and chrome.")
    }

    private func createAccount(_ app: XCUIApplication) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Contrast source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready); save.tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
    }
}

private enum RegularCaptionPixels {
    /// Selects an observed glyph band from native screenshot pixels, never a synthesized baseline.
    /// `leading` skips that many pixels at the leading edge, such as a row mark that is not text.
    static func line(_ image: CGImage, index: Int, widthFraction: Double = 1, leading: Int = 0) throws -> CGImage {
        let width = Int(Double(image.width) * widthFraction) - leading
        let cropped = try XCTUnwrap(
            image.cropping(to: CGRect(x: leading, y: 0, width: width, height: image.height)))
        let bytes = try rgba(cropped)
        var bands: [ClosedRange<Int>] = []
        for row in 0..<cropped.height {
            let ink = (8..<max(9, width - 8)).filter { column in
                let offset = (row * width + column) * 4
                let red = Int(bytes[offset]), green = Int(bytes[offset + 1]), blue = Int(bytes[offset + 2])
                return abs(red - green) < 12 && abs(green - blue) < 12 && max(red, green, blue) < 210
            }.count
            guard ink >= 6 else { continue }
            if let last = bands.last, row - last.upperBound <= 3 {
                bands[bands.count - 1] = last.lowerBound...row
            } else {
                bands.append(row...row)
            }
        }
        XCTAssertGreaterThan(bands.count, index, "The expected actual caption glyph band must be present.")
        let band = try XCTUnwrap(bands.indices.contains(index) ? bands[index] : nil)
        let top = max(0, band.lowerBound - 2), bottom = min(cropped.height, band.upperBound + 3)
        return try XCTUnwrap(cropped.cropping(to: CGRect(x: 0, y: top, width: width, height: bottom - top)))
    }

    static func contrast(_ image: CGImage) throws -> Double {
        let bytes = try rgba(image)
        var colors: [Int: Int] = [:]
        for index in stride(from: 0, to: bytes.count, by: 4) where bytes[index + 3] == 255 {
            let rgb = Int(bytes[index]) << 16 | Int(bytes[index + 1]) << 8 | Int(bytes[index + 2])
            colors[rgb, default: 0] += 1
        }
        // A ground with a soft gradient (the hero aurora) has no single color, so near colors count together
        // and the ground is the most frequent color of the most frequent group.
        var groups: [Int: Int] = [:]
        for (rgb, count) in colors { groups[rgb & 0xF8F8F8, default: 0] += count }
        let ground = try XCTUnwrap(groups.max { $0.value < $1.value }?.key)
        let background = try XCTUnwrap(
            colors.filter { $0.key & 0xF8F8F8 == ground }.max { $0.value < $1.value }?.key)
        let backgroundLuminance = luminance(background)
        let foreground = try XCTUnwrap(
            colors.filter { luminance($0.key) < backgroundLuminance - 0.05 }
                .max { $0.value < $1.value })
        XCTAssertGreaterThanOrEqual(foreground.value, 12, "An actual flat glyph core must be present.")
        return (backgroundLuminance + 0.05) / (luminance(foreground.key) + 0.05)
    }

    private static func rgba(_ image: CGImage) throws -> [UInt8] {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(
                CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height,
                    bitsPerComponent: 8, bytesPerRow: image.width * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        return bytes
    }

    private static func luminance(_ rgb: Int) -> Double {
        let channels = [Double((rgb >> 16) & 255), Double((rgb >> 8) & 255), Double(rgb & 255)].map { component in
            let value = component / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722
    }
}
