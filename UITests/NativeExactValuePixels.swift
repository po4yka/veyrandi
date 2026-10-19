import CoreGraphics
import Foundation
import Vision
import XCTest

enum NativeExactValuePixels {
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
        for index in stride(from: 0, to: bytes.count, by: 4) where bytes[index + 3] == 255 {
            let rgb = Int(bytes[index]) << 16 | Int(bytes[index + 1]) << 8 | Int(bytes[index + 2])
            colors[rgb, default: 0] += 1
        }
        let background = try XCTUnwrap(colors.max { $0.value < $1.value }?.key)
        let backgroundLuminance = luminance(background)
        let foreground = try XCTUnwrap(
            colors.filter { abs(luminance($0.key) - backgroundLuminance) > 0.05 }.max { $0.value < $1.value })
        XCTAssertGreaterThanOrEqual(foreground.value, 12, "An actual flat glyph core must exist.")
        let foregroundLuminance = luminance(foreground.key)
        return (max(backgroundLuminance, foregroundLuminance) + 0.05)
            / (min(backgroundLuminance, foregroundLuminance) + 0.05)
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
