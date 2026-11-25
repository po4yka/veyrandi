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
        // This is a check of the appearance before OCR, not of contrast. The neutral light of a pushed page is
        // behind the title (measured 227), so the canvas is light, not white; a dark canvas is below 50.
        XCTAssertGreaterThan(median, 200, "The actual title canvas must be light before OCR.")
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
            // The interval is on the veil, which is not one flat color: the reading is the ink of the line.
            let ratio = try XCTUnwrap(
                ShellPixelContrast.inkRatio(rgba: try rgba(pixels)), "Each component needs pixels to measure.")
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
        let recognized = try observedText(
            in: image, orientation: .up, source: UIImage(cgImage: image), request: request)
        var boxes: [CGRect] = []
        for observation in recognized.observations {
            guard let candidate = observation.topCandidates(1).first else { continue }
            if let range = ShellTextReading.exactAmountRange(expected, in: candidate.string),
                let rectangle = try candidate.boundingBox(for: range)
            {
                boxes.append(rectangle.boundingBox)
            } else if ShellTextReading.commaSpacing(candidate.string) == ShellTextReading.commaSpacing(expected) {
                // Vision can leave out the space after a comma on the veil; the observation is the whole value.
                boxes.append(observation.boundingBox)
            }
        }
        if boxes.count != 1 {
            let candidates = recognized.observations.flatMap { $0.topCandidates(3) }.map {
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
        return try glyphs(in: recognized.image, box: box)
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

    /// Actual coverage supplies membership; all measured colors remain from the whole original native screenshot.
    static func glyphContrast(in image: CGImage, coverage: CGImage) throws -> ShellPixelContrast.GlyphReading {
        _ = try XCTUnwrap(
            image.width == coverage.width && image.height == coverage.height ? true : nil,
            "Coverage and the original source must share the exact physical canvas.")
        let alpha = try rgba(coverage).enumerated().compactMap { $0.offset % 4 == 3 ? $0.element : nil }
        return try XCTUnwrap(
            ShellPixelContrast.readGlyph(rgba: try rgba(image), width: image.width, height: image.height, alpha: alpha),
            "The complete actual support, full-coverage ink and neighboring original canvas must be measurable.")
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
        let reading = try XCTUnwrap(
            ShellPixelContrast.read(rgba: try rgba(image), width: image.width, height: image.height),
            "The actual source pixels must supply a background and an identical flat glyph core.")
        XCTAssertGreaterThanOrEqual(reading.flatCoreCount, 12, "An actual flat glyph core must exist.")
        return reading.ratio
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

}

extension NativeExactValuePixels {
    /// The contrast check of a page on the veil (docs/testing.md, "Contrast on the veil"). The system contrast
    /// audit gives wrong reports on a translucent surface, so each visible text of the content is measured from
    /// its own pixels, one line at a time, with the floor of 4.5:1. A text with no readable line fails. A button
    /// with a symbol and no text has no line and is not measured; a disabled control is not measured.
    @MainActor static func assertVeilTextContrast(
        in content: XCUIElement, app: XCUIApplication, name: String, file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let window = app.windows.firstMatch.frame
        let top = app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame.maxY : window.minY
        let bottom = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : window.maxY
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        let texts = content.descendants(matching: .staticText).allElementsBoundByIndex.map { ($0, true) }
        let buttons = content.descendants(matching: .button).allElementsBoundByIndex.map { ($0, false) }
        var readings: [String] = []
        for (element, isText) in texts + buttons {
            guard element.exists, element.isEnabled, !element.label.isEmpty, !element.frame.isEmpty,
                viewport.contains(element.frame), let pixels = element.screenshot().image.cgImage
            else { continue }
            let lines = textLines(in: pixels)
            if lines.isEmpty, isText {
                XCTFail("The text \"\(element.label)\" has no line that Vision can read.", file: file, line: line)
            }
            for glyphs in lines {
                guard let bytes = try? rgba(glyphs), let ratio = ShellPixelContrast.inkRatio(rgba: bytes) else {
                    XCTFail("The text \"\(element.label)\" cannot be measured.", file: file, line: line)
                    continue
                }
                let value = (ratio * 100).rounded() / 100
                readings.append("\(value):1 \(element.label)")
                XCTAssertGreaterThanOrEqual(
                    ratio, 4.5, "The text \"\(element.label)\" has \(value):1 on the veil; the floor is 4.5:1.",
                    file: file, line: line)
            }
        }
        XCTAssertFalse(readings.isEmpty, "The page must show text to measure.", file: file, line: line)
        retainInterval(
            XCTAttachment(string: readings.joined(separator: "\n")), name: name + " pixel contrast of each text")
    }

    /// The crop of each line of text that Vision reads in the image.
    private static func textLines(in image: CGImage) -> [CGImage] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try? VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { try? glyphs(in: image, box: $0.boundingBox) }
    }

    /// Detects all text without expected words and returns final boxes on the matching original-pixel crop.
    @MainActor static func observedText(
        in image: CGImage, orientation: CGImagePropertyOrientation, source: UIImage, request: VNRecognizeTextRequest
    ) throws -> (image: CGImage, observations: [VNRecognizedTextObservation]) {
        retainInterval(XCTAttachment(image: source), name: "Original complete observed-text source pixels")
        try VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:]).perform([request])
        let initial = request.results ?? []
        let textCrop = try XCTUnwrap(
            ShellTextReading.observedTextCrop(
                initial.map(\.boundingBox),
                rasterSize: CGSize(width: image.width, height: image.height),
                orientation: orientation),
            "Every actual text observation must define a nonempty original-pixel crop.")
        let textImage = try XCTUnwrap(image.cropping(to: textCrop))
        let readings = initial.map { "\($0.boundingBox) \($0.topCandidates(1).map(\.string))" }
        let detected = XCTAttachment(
            string: "all original observations: \(readings); original raster: \(image.width)×\(image.height); "
                + "outward all-text crop with a margin of half the smallest line height: \(textCrop)")
        retainInterval(detected, name: "All original text observations and physical crop")
        let textPixels = XCTAttachment(
            image: UIImage(cgImage: textImage, scale: source.scale, orientation: source.imageOrientation))
        retainInterval(textPixels, name: "All observed text original pixels")
        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = request.recognitionLevel
        textRequest.recognitionLanguages = request.recognitionLanguages
        textRequest.usesLanguageCorrection = request.usesLanguageCorrection
        textRequest.revision = request.revision
        try VNImageRequestHandler(cgImage: textImage, orientation: orientation, options: [:]).perform([textRequest])
        let observations = textRequest.results ?? []
        let finalReadings = observations.map { "\($0.boundingBox) \($0.topCandidates(1).map(\.string))" }
        retainInterval(
            XCTAttachment(string: "Final original-pixel crop observations: \(finalReadings)"),
            name: "Final observed-text raw OCR observations")
        return (textImage, observations)
    }

}
