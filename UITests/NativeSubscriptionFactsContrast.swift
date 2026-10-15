import CoreGraphics
import Foundation
import UIKit
import Vision
import XCTest

@MainActor
extension NativeSubscriptionTests {
    /// Measures only the exact money glyphs, so the black row label cannot hide a gray value failure.
    func assertSubscriptionFactsContrast(in app: XCUIApplication) async throws {
        for (identifier, value) in [
            ("native.subscription.normalized", "€15.00"),
            ("native.subscription.actual", "€0.00"),
            ("native.subscription.scheduled", "€0.00"),
        ] {
            let row = app.shellElement(identifier)
            showSubscriptionFact(row, in: app)
            let light = try await waitForShellCanvas(in: row, appearance: .light)
            XCTAssertTrue(light, "Measure the actual light canvas, not only the requested OS setting.")
            let source = try XCTUnwrap(row.screenshot().image.cgImage)
            let pixels = try SubscriptionFactPixels.exactValue(value, in: source)
            try measureSubscriptionContrast(pixels, name: identifier + " exact " + value)
        }
        for label in [
            "Only explicitly linked records count as recorded charges.",
            "Forecasts and declared access do not record a payment.",
        ] {
            let caption = app.staticTexts[label]
            showSubscriptionFact(caption, in: app)
            try measureSubscriptionContrast(try XCTUnwrap(caption.screenshot().image.cgImage), name: label)
        }
    }

    private func showSubscriptionFact(_ element: XCUIElement, in app: XCUIApplication) {
        let visible = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 140)
        for _ in 0..<16 {
            if element.exists && visible.contains(element.frame) { break }
            let moveDown = element.exists && element.frame.minY < visible.minY
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: moveDown ? 120 : -120)))
        }
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(visible.contains(element.frame), "Measure complete text clear of navigation and the tab bar.")
    }

    private func measureSubscriptionContrast(_ pixels: CGImage, name: String) throws {
        let image = XCTAttachment(image: UIImage(cgImage: pixels))
        image.name = name + " native leaf pixels"; image.lifetime = .keepAlways; add(image)
        let ratio = try SubscriptionFactPixels.contrast(pixels)
        let reading = XCTAttachment(string: "Exact native glyph contrast: \(ratio); floor:4.5; source: \(name)")
        reading.name = "Subscription fact contrast reading"; reading.lifetime = .keepAlways; add(reading)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Actual regular value/caption glyphs must meet DESIGN.md.")
    }
}

enum SubscriptionFactPixels {
    static func exactValue(_ expected: String, in image: CGImage) throws -> CGImage {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        var boxes: [CGRect] = []
        for observation in request.results ?? [] {
            guard let candidate = observation.topCandidates(1).first,
                let range = candidate.string.range(of: expected),
                let rectangle = try candidate.boundingBox(for: range)
            else { continue }
            if range.upperBound < candidate.string.endIndex, candidate.string[range.upperBound].isNumber { continue }
            boxes.append(rectangle.boundingBox)
        }
        XCTAssertEqual(boxes.count, 1, "The exact original currency and amount must occur once inside its row.")
        let box = try XCTUnwrap(boxes.count == 1 ? boxes.first : nil)
        let width = CGFloat(image.width), height = CGFloat(image.height)
        let pixels = CGRect(
            x: box.minX * width, y: (1 - box.maxY) * height, width: box.width * width, height: box.height * height
        )
        .insetBy(dx: -2, dy: -2).integral.intersection(CGRect(x: 0, y: 0, width: width, height: height))
        return try XCTUnwrap(image.cropping(to: pixels), "The exact value glyph crop must have real pixels.")
    }

    static func contrast(_ image: CGImage) throws -> Double {
        let bytes = try rgba(image)
        var colors: [Int: Int] = [:]
        for index in stride(from: 0, to: bytes.count, by: 4) where bytes[index + 3] == 255 {
            let rgb = Int(bytes[index]) << 16 | Int(bytes[index + 1]) << 8 | Int(bytes[index + 2])
            colors[rgb, default: 0] += 1
        }
        let background = try XCTUnwrap(colors.max { $0.value < $1.value }?.key)
        let backgroundLuminance = luminance(background)
        let foreground = try XCTUnwrap(
            colors.filter { luminance($0.key) < backgroundLuminance - 0.05 }.max { $0.value < $1.value })
        XCTAssertGreaterThanOrEqual(foreground.value, 12, "An actual flat glyph core must exist.")
        return (backgroundLuminance + 0.05) / (luminance(foreground.key) + 0.05)
    }

    private static func rgba(_ image: CGImage) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let colorSpace = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(
                CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: colorSpace,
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
