import CoreGraphics
import UIKit
import XCTest

@MainActor
extension NativeInvestmentTests {
    /// Measures only exact right-hand fact glyphs; the row's left label cannot conceal a failure.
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
        for _ in 0..<8 where !quantity.exists || !viewport.contains(quantity.frame) {
            app.swipeDown()
        }
        let dateRow = app.shellElement("native.investment.positionDate")
        showInvestmentFact(dateRow, in: app)
        let label = dateRow.label
        let prefix = "Position date, "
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
            showInvestmentFact(row, in: app)
            let light = try await waitForShellCanvas(in: row, appearance: .light)
            XCTAssertTrue(light, "Measure the actual light canvas, not only the requested OS setting.")
            let pixels = try XCTUnwrap(row.screenshot().image.cgImage)
            let glyphs = try NativeExactValuePixels.exactValue(expected, in: pixels)
            try measureInvestmentFact(glyphs, name: identifier + " exact " + expected)
        }
        let caption = app.staticTexts["Valuation uses ownership. Cost basis describes the full position."]
        showInvestmentFact(caption, in: app)
        try measureInvestmentFact(try XCTUnwrap(caption.screenshot().image.cgImage), name: caption.label)
    }

    private func showInvestmentFact(_ element: XCUIElement, in app: XCUIApplication) {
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
            let moveDown = element.exists && element.frame.minY < viewport.minY
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: moveDown ? 120 : -120)))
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
