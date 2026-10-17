import CoreGraphics
import Foundation
import ImageIO
import UIKit
import Vision
import XCTest

enum NativeExactValuePixels {
    /// Reads the entire measured title crop, then returns only its actual observed glyph pixels.
    @MainActor static func completeLightText(
        _ expected: String, in image: CGImage, orientation: CGImagePropertyOrientation
    ) throws -> CGImage {
        let bytes = try rgba(image)
        var brightness: [Int] = [], nonopaque = 0
        for index in stride(from: 0, to: bytes.count, by: 4) {
            if bytes[index + 3] != 255 { nonopaque += 1 }
            brightness.append((Int(bytes[index]) + Int(bytes[index + 1]) + Int(bytes[index + 2])) / 3)
        }
        brightness.sort()
        let median = try XCTUnwrap(brightness.isEmpty ? nil : brightness[brightness.count / 2])
        XCTAssertEqual(nonopaque, 0, "The actual rendered title canvas must be opaque.")
        XCTAssertGreaterThan(median, 230, "The actual title canvas must be light before OCR.")
        retainInterval(
            XCTAttachment(string: "Median opaque sRGB channel mean: \(median); nonopaque pixels: \(nonopaque)"),
            name: "Budget title actual canvas appearance")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        XCTAssertTrue(try request.supportedRecognitionLanguages().contains("en-US"))
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:]).perform([request])
        let observations = (request.results ?? []).compactMap { observation in
            observation.topCandidates(1).first.map {
                ShellTextReading.Line(text: $0.string, bounds: observation.boundingBox)
            }
        }
        let reading = ShellTextReading.reading(observations)
        retainInterval(
            XCTAttachment(
                string: "Actual title OCR: \(observations.map { "\($0.text) \($0.bounds)" }); "
                    + "semantic reading: \(reading)"),
            name: "Budget title raw complete OCR observations")
        XCTAssertEqual(
            reading, expected.lowercased(), "The title pixels must contain the complete untruncated phrase.")
        let bounds = try XCTUnwrap(observations.map(\.bounds).reduce(nil as CGRect?) { $0?.union($1) ?? $1 })
        let rotated =
            orientation == .left || orientation == .right
            || orientation == .leftMirrored || orientation == .rightMirrored
        let displayWidth = CGFloat(rotated ? image.height : image.width)
        let displayHeight = CGFloat(rotated ? image.width : image.height)
        let region = bounds.insetBy(dx: -2 / displayWidth, dy: -2 / displayHeight)
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        let crop = try XCTUnwrap(
            ShellTextReading.recognitionCrop(
                region: region, rasterSize: CGSize(width: image.width, height: image.height), orientation: orientation),
            "The complete observed title must have a finite positive actual glyph crop.")
        retainInterval(
            XCTAttachment(
                string: "Actual observed title bounds: \(bounds); normalized margin: \(region); raw crop: \(crop)"),
            name: "Budget title actual glyph geometry")
        return try XCTUnwrap(image.cropping(to: crop), "The complete observed native title needs actual pixels.")
    }

    /// Dates remain exact; only the single interval delimiter has two possible OCR spellings.
    @MainActor static func dateInterval(_ expected: String, in image: CGImage) throws {
        retainInterval(XCTAttachment(image: UIImage(cgImage: image)), name: "Original complete date interval pixels")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let observations = request.results ?? []
        let raw = observations.map { observation in
            "box: \(observation.boundingBox); top candidate: \(observation.topCandidates(1).map(\.string)); "
                + "confidence: \(observation.topCandidates(1).map(\.confidence))"
        }
        retainInterval(
            XCTAttachment(string: raw.joined(separator: "\n")), name: "Raw complete date interval OCR observations")
        XCTAssertEqual(observations.count, 1, "The complete interval must produce one actual text observation.")
        let observation = try XCTUnwrap(observations.count == 1 ? observations.first : nil)
        let candidate = try XCTUnwrap(observation.topCandidates(1).first)
        let ranges = try intervalRanges(expected, recognized: candidate.string)
        retainInterval(
            XCTAttachment(string: "Expected AX interval: \(expected)\nActual top candidate: \(candidate.string)"),
            name: "Complete exact date interval reading")
        let boxes = try ranges.map { range in
            let rectangle = try XCTUnwrap(try candidate.boundingBox(for: range))
            let box = rectangle.boundingBox
            let valid =
                box.minX.isFinite && box.minY.isFinite && box.width.isFinite && box.height.isFinite
                && box.width > 0 && box.height > 0
            return try XCTUnwrap(valid ? box : nil, "Every actual interval component needs a finite positive box.")
        }
        XCTAssertLessThanOrEqual(boxes[0].maxX, boxes[1].minX, "The first date must precede a separate delimiter.")
        XCTAssertLessThanOrEqual(boxes[1].maxX, boxes[2].minX, "The delimiter must precede the separate second date.")
        let components = [
            "First complete date", "Visible interval delimiter", "Second complete date", "Whole interval",
        ]
        for (index, box) in (boxes + [observation.boundingBox]).enumerated() {
            let pixels = try glyphs(in: image, box: box)
            let ratio = try contrast(pixels)
            retainInterval(XCTAttachment(image: UIImage(cgImage: pixels)), name: components[index] + " actual glyphs")
            let source = index < ranges.count ? String(candidate.string[ranges[index]]) : candidate.string
            retainInterval(
                XCTAttachment(string: "Actual text: \(source); actual box: \(box); contrast: \(ratio); floor: 4.5"),
                name: components[index] + " exact geometry and contrast")
            XCTAssertGreaterThanOrEqual(ratio, 4.5, "Each complete date, delimiter and whole interval must meet 4.5:1.")
        }
    }

    private static func intervalRanges(_ expected: String, recognized: String) throws -> [Range<String.Index>] {
        let dates = expected.components(separatedBy: " – ")
        let valid = dates.count == 2 && dates.allSatisfy { !$0.isEmpty } && dates.first != dates.last
        _ = try XCTUnwrap(valid ? true : nil, "The accepted interval needs two distinct complete financial dates.")
        let complete = recognized == dates[0] + " – " + dates[1] || recognized == dates[0] + " - " + dates[1]
        _ = try XCTUnwrap(
            complete ? true : nil, "The entire OCR candidate must retain both exact dates and one delimiter.")
        for date in dates {
            let unique = recognized.components(separatedBy: date).count == 2
            _ = try XCTUnwrap(unique ? true : nil, "Each complete date must occur exactly once.")
        }
        let first = try XCTUnwrap(recognized.range(of: dates[0]))
        let second = try XCTUnwrap(recognized.range(of: dates[1]))
        let delimiterStart = recognized.index(after: first.upperBound)
        let delimiter = delimiterStart..<recognized.index(after: delimiterStart)
        XCTAssertEqual(recognized[first.upperBound..<delimiter.lowerBound], " ")
        XCTAssertEqual(recognized[delimiter.upperBound..<second.lowerBound], " ")
        return [first, delimiter, second]
    }

    @MainActor private static func retainInterval(_ attachment: XCTAttachment, name: String) {
        attachment.name = name; attachment.lifetime = .keepAlways
        XCTContext.runActivity(named: name) { $0.add(attachment) }
    }

    @MainActor static func exactValue(_ expected: String, in image: CGImage) throws -> CGImage {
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
        if boxes.count != 1 {
            let candidates = (request.results ?? []).flatMap { $0.topCandidates(3) }.map {
                "text: \($0.string); confidence: \($0.confidence)"
            }
            let reading = XCTAttachment(
                string: "Expected exact text: \(expected); exact box count: \(boxes.count)\n"
                    + candidates.joined(separator: "\n"))
            reading.name = "Original iOS Vision exact-text failure candidates"; reading.lifetime = .keepAlways
            XCTContext.runActivity(named: "Unchanged exact native OCR failure") { $0.add(reading) }
        }
        XCTAssertEqual(boxes.count, 1, "The exact original currency and amount must occur once inside its row.")
        let box = try XCTUnwrap(boxes.count == 1 ? boxes.first : nil)
        return try glyphs(in: image, box: box)
    }

    /// The exact native label identifies a complete caption; this observation excludes row decorations.
    static func textLeaf(in image: CGImage) throws -> CGImage {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let observations = request.results ?? []
        XCTAssertEqual(observations.count, 1, "A complete caption crop must contain exactly one text observation.")
        let observation = try XCTUnwrap(observations.count == 1 ? observations.first : nil)
        return try glyphs(in: image, box: observation.boundingBox)
    }

    /// Checks native mask geometry; contrast always receives the complete original raster.
    @MainActor static func symbol(in image: CGImage) throws -> CGImage {
        let bytes = try rgba(image)
        var colors: [Int: Int] = [:]
        for index in stride(from: 0, to: bytes.count, by: 4) where bytes[index + 3] == 255 {
            let rgb = Int(bytes[index]) << 16 | Int(bytes[index + 1]) << 8 | Int(bytes[index + 2])
            colors[rgb, default: 0] += 1
        }
        let background = try XCTUnwrap(colors.max { $0.value < $1.value }?.key)
        let mask = try XCTUnwrap(ShellSymbolPixels.mask(in: image), "The actual symbol needs an automatic ink mask.")
        retainInterval(XCTAttachment(image: UIImage(cgImage: mask)), name: "Native symbol automatic grayscale ink mask")
        let maskBytes = try rgba(mask)
        var eligible = (0..<(image.width * image.height)).map { pixel in
            let index = pixel * 4
            return bytes[index + 3] == 255 && maskBytes[index + 3] == 255
                && maskBytes[index] == 0 && maskBytes[index + 1] == 0 && maskBytes[index + 2] == 0
        }
        var components: [SymbolComponent] = []
        for pixel in eligible.indices where eligible[pixel] {
            components.append(
                symbolComponent(from: pixel, eligible: &eligible, width: image.width, height: image.height))
        }
        let geometry = components.map {
            "pixels: \($0.pixels); bounds: \($0.bounds); touches raster border: \($0.touchesBorder)"
        }
        let attachment = XCTAttachment(
            string: "Raster: \(image.width) × \(image.height); background RGB: \(background)\n"
                + geometry.joined(separator: "\n"))
        let activityName = "Native symbol connected component geometry"
        attachment.name = activityName; attachment.lifetime = .keepAlways
        XCTContext.runActivity(named: activityName) { $0.add(attachment) }
        let interior = components.filter { !$0.touchesBorder && $0.pixels >= 12 }
        XCTAssertEqual(interior.count, 1, "A native symbol must have exactly one interior ink component.")
        _ = try XCTUnwrap(interior.count == 1 ? interior.first : nil)
        // Otsu can omit faint regions. Do not use its bounds to remove any source pixels from contrast.
        return image
    }

    private struct SymbolComponent {
        let pixels: Int
        let bounds: CGRect
        let touchesBorder: Bool
    }

    private static func symbolComponent(
        from seed: Int, eligible: inout [Bool], width: Int, height: Int
    ) -> SymbolComponent {
        var pending = [seed], count = 0, touchesBorder = false
        var minX = width, minY = height, maxX = 0, maxY = 0
        eligible[seed] = false
        while let pixel = pending.popLast() {
            let pixelX = pixel % width, pixelY = pixel / width
            count += 1
            minX = min(minX, pixelX); minY = min(minY, pixelY)
            maxX = max(maxX, pixelX); maxY = max(maxY, pixelY)
            touchesBorder = touchesBorder || pixelX == 0 || pixelY == 0 || pixelX == width - 1 || pixelY == height - 1
            for neighborY in max(0, pixelY - 1)...min(height - 1, pixelY + 1) {
                for neighborX in max(0, pixelX - 1)...min(width - 1, pixelX + 1) {
                    let neighbor = neighborY * width + neighborX
                    if eligible[neighbor] {
                        eligible[neighbor] = false; pending.append(neighbor)
                    }
                }
            }
        }
        return SymbolComponent(
            pixels: count, bounds: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1),
            touchesBorder: touchesBorder)
    }

    private static func glyphs(in image: CGImage, box: CGRect) throws -> CGImage {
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
        var borderColors: [Int: Int] = [:]
        for index in stride(from: 0, to: bytes.count, by: 4) where bytes[index + 3] == 255 {
            let rgb = Int(bytes[index]) << 16 | Int(bytes[index + 1]) << 8 | Int(bytes[index + 2])
            colors[rgb, default: 0] += 1
            let pixel = index / 4, pixelX = pixel % image.width, pixelY = pixel / image.width
            if pixelX == 0 || pixelY == 0 || pixelX == image.width - 1 || pixelY == image.height - 1 {
                borderColors[rgb, default: 0] += 1
            }
        }
        // Glyph crops include their actual background margin. Dense bold ink can
        // occupy most of the interior, so sample the background at the crop border.
        let background = try XCTUnwrap(borderColors.max { $0.value < $1.value }?.key)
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
