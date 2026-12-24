import CoreGraphics
import UIKit
import XCTest

@MainActor
extension NativeInvestmentTests {
    func assertInvestmentDetailContrast(in app: XCUIApplication, marketValue: String) async throws {
        let quantity = app.shellElement("native.investment.currentQuantity")
        let window = app.windows.firstMatch.frame
        let navigation = app.visibleNavigationBarBottom()
        let tabs = app.tabBars.firstMatch
        XCTAssertTrue(
            app.navigationBars.firstMatch.exists && navigation != nil && tabs.exists,
            "A visible navigation bar must bound the investment detail: \(app.navigationBarFacts)")
        let top = max(window.minY, navigation ?? window.maxY) + 8
        let bottom = min(window.maxY, tabs.frame.minY) - 8
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
        for _ in 0..<8 {
            guard !quantity.exists || !viewport.contains(quantity.frame) else { break }
            app.swipeDown()
        }
        let dateRow = app.shellElement("native.investment.positionDate")
        showInvestmentFact(dateRow, in: app)
        let label = dateRow.label
        let prefix = "Held since, "
        let acceptedDate = try XCTUnwrap(
            label.hasPrefix(prefix) ? String(label.dropFirst(prefix.count)) : nil,
            "The accepted position date must retain its exact semantic label before OCR.")
        XCTAssertFalse(acceptedDate.isEmpty, "An empty date cannot supply source glyphs.")
        for (identifier, expected) in [
            ("native.investment.quantityUnit", "shares"), ("native.investment.costCurrency", "EUR"),
            ("native.investment.currentQuantity", "10"), ("native.investment.currentOwnership", "50%"),
            ("native.investment.currentCost", "€100.00"), ("native.investment.currentValue", marketValue),
            ("native.investment.positionDate", acceptedDate),
        ] {
            let row = app.shellElement(identifier)
            showInvestmentFact(row, above: identifier.hasSuffix("currentValue"), in: app)
            let light = try await waitForShellCanvas(in: row, appearance: .light)
            XCTAssertTrue(light, "Measure the actual light canvas, not only the requested OS setting.")
            let image = try XCTUnwrap(row.screenshot().image.cgImage)
            let start = identifier.hasSuffix("currentValue") ? 0 : image.width / 2
            let pixels = try XCTUnwrap(
                image.cropping(to: CGRect(x: start, y: 0, width: image.width - start, height: image.height)))
            let glyphs = try NativeExactValuePixels.exactValue(expected, in: pixels)
            try measureInvestmentFact(glyphs, name: identifier + " exact " + expected)
        }
        let caption = app.staticTexts["The value counts your share. The purchase cost is for the whole holding."]
        showInvestmentFact(caption, in: app)
        let image = try XCTUnwrap(caption.screenshot().image.cgImage)
        let inside = CGRect(x: 0, y: 0, width: image.width, height: image.height).insetBy(dx: 40, dy: 40)
        try measureInvestmentFact(try XCTUnwrap(image.cropping(to: inside)), name: caption.label)
    }

    private func showInvestmentFact(_ element: XCUIElement, above: Bool = false, in app: XCUIApplication) {
        let window = app.windows.firstMatch.frame
        let navigation = app.visibleNavigationBarBottom()
        let tabs = app.tabBars.firstMatch
        XCTAssertTrue(
            app.navigationBars.firstMatch.exists && navigation != nil && tabs.exists,
            "A visible navigation bar must bound the investment detail: \(app.navigationBarFacts)")
        let top = max(window.minY, navigation ?? window.maxY) + 8
        let bottom = min(window.maxY, tabs.frame.minY) - 8
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: max(0, bottom - top))
        for _ in 0..<16 {
            if element.exists && viewport.contains(element.frame) { break }
            let moveDown = element.exists ? element.frame.minY < viewport.minY : above
            dragInvestmentForm(toward: element, viewport: viewport, absentStep: 120, down: moveDown, in: app)
        }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            viewport.contains(element.frame), "The entire fact must be clear of native chrome before capture.")
    }

    private func measureInvestmentFact(_ glyphs: CGImage, name: String) throws {
        let capture = XCTAttachment(image: UIImage(cgImage: glyphs))
        capture.name = name + " native glyph pixels"; capture.lifetime = .keepAlways; add(capture)
        let ratio = try NativeExactValuePixels.contrast(glyphs)
        let reading = XCTAttachment(string: "Actual exact native glyph contrast: \(ratio); floor:4.5; source: \(name)")
        reading.name = name + " contrast reading"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Actual regular value/context glyphs must meet DESIGN.md.")
    }
}
