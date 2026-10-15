import CoreGraphics
import UIKit
import XCTest

@MainActor
extension NativeInvestmentTests {
    /// Uses the captured original date and exact identified glyph ranges, never the current clock or row label ink.
    func assertInvestmentPriceReviewContrast(in app: XCUIApplication, originalDate: String?) async throws {
        let label = try XCTUnwrap(originalDate, "The accepted original quote date must be captured before correction.")
        let prefix = "Price date, "
        let date = try XCTUnwrap(
            label.hasPrefix(prefix) ? String(label.dropFirst(prefix.count)) : nil,
            "The exact English date label must retain its explicit semantic prefix.")
        let originalHeader = app.staticTexts["Original price"]
        let viewport = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 140)
        for _ in 0..<10 where !originalHeader.exists || !viewport.contains(originalHeader.frame) { app.swipeDown() }
        for (header, identifier, price) in [
            ("Original price", "native.investment.price.review.original", "€20.00"),
            ("Proposed price", "native.investment.price.review", "€25.00"),
        ] {
            try await priceContrast(app.staticTexts[header], expected: header, app: app)
            for (suffix, expected) in [
                ("amount", price), ("currency", "EUR"), ("date", date),
                ("origin", "Manual price"), ("selection", "Selected for valuation"),
            ] {
                try await priceContrast(app.shellElement(identifier + "." + suffix), expected: expected, app: app)
            }
        }
    }

    private func priceContrast(_ row: XCUIElement, expected: String, app: XCUIApplication) async throws {
        let viewport = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 140)
        for _ in 0..<10 {
            if row.exists && viewport.contains(row.frame) { break }
            if row.exists && row.frame.minY < viewport.minY { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(viewport.contains(row.frame), "Measure the full quote fact clear of native chrome.")
        let light = try await waitForShellCanvas(in: row, appearance: .light)
        XCTAssertTrue(light, "The actual quote fact canvas must reach light appearance.")
        let source = try XCTUnwrap(row.screenshot().image.cgImage)
        let glyphs = try NativeExactValuePixels.exactValue(expected, in: source)
        try measurePriceGlyphs(glyphs, name: row.identifier + " exact " + expected)
    }

    private func measurePriceGlyphs(_ glyphs: CGImage, name: String) throws {
        let image = XCTAttachment(image: UIImage(cgImage: glyphs))
        image.name = name + " actual quote glyphs"; image.lifetime = .keepAlways; add(image)
        let ratio = try NativeExactValuePixels.contrast(glyphs)
        let reading = XCTAttachment(string: "Exact quote fact contrast: \(ratio); floor:4.5; source: \(name)")
        reading.name = name + " quote contrast reading"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Necessary quote value/context/header glyphs must meet DESIGN.md.")
    }
}
