import CoreGraphics
import Vision
import XCTest

/// Reads complete native title pixels and checks their actual canvas appearance.
@MainActor
extension XCTestCase {
    func assertRenderedShellText(
        _ element: XCUIElement, iconFrame: CGRect?, equals title: String, language: String,
        appearance: XCUIDevice.Appearance
    ) throws {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        XCTAssertTrue(
            try request.supportedRecognitionLanguages().contains(language), "Vision must support \(language).")
        request.recognitionLanguages = [language]
        let frame = element.frame
        let screenshot = element.screenshot()
        XCTAssertEqual(
            screenshot.image.size.width, element.frame.width, accuracy: 1, "The crop must match its AX width.")
        XCTAssertEqual(
            screenshot.image.size.height, element.frame.height, accuracy: 1, "The crop must match its AX height.")
        let geometry = XCTAttachment(
            string:
                "AX frame: \(element.frame); image size: \(screenshot.image.size); scale: \(screenshot.image.scale); "
                + "orientation: \(screenshot.image.imageOrientation.rawValue); pixels: "
                + "\(screenshot.image.cgImage?.width ?? 0)×\(screenshot.image.cgImage?.height ?? 0); "
                + "icon frame: \(String(describing: iconFrame)); "
                + "requested appearance: \(appearance.rawValue); "
                + "provider appearance: \(XCUIDevice.shared.appearance.rawValue)"
        )
        geometry.name = "Rendered title capture geometry"
        geometry.lifetime = .keepAlways
        add(geometry)
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "Rendered \(element.identifier) title"
        attachment.lifetime = .keepAlways
        add(attachment)
        let titleRegion = try renderedTitleRegion(frame: frame, iconFrame: iconFrame)
        request.regionOfInterest = titleRegion
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let median = try canvasMedian(in: image)
        let canvas = XCTAttachment(
            string: "normalized title ROI: \(titleRegion); median opaque sRGB channel mean: \(median); "
                + "requested appearance: \(appearance.rawValue)")
        canvas.name = "Rendered title canvas appearance"
        canvas.lifetime = .keepAlways
        add(canvas)
        if appearance == .light {
            XCTAssertGreaterThan(median, 230, "The actual title canvas must be light before OCR.")
        } else {
            XCTAssertLessThan(median, 50, "The actual title canvas must be dark before OCR.")
        }
        try VNImageRequestHandler(data: screenshot.pngRepresentation, options: [:]).perform([request])
        let lines = (request.results ?? []).sorted { $0.boundingBox.midY > $1.boundingBox.midY }
        let text = lines.compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: " ").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        XCTAssertEqual(text, title, "The actual title pixels must contain the complete phrase without truncation.")
    }

    private func renderedTitleRegion(frame: CGRect, iconFrame: CGRect?) throws -> CGRect {
        XCTAssertGreaterThan(frame.width, 0)
        XCTAssertGreaterThan(frame.height, 0)
        let whole = CGRect(x: 0, y: 0, width: 1, height: 1)
        guard let iconFrame, !iconFrame.isEmpty else { return whole }
        XCTAssertFalse(iconFrame.isInfinite, "The actual decorative icon geometry must be finite.")
        if !frame.intersects(iconFrame) { return whole }
        XCTAssertTrue(frame.contains(iconFrame), "A decorative icon must not partly overlap the complete text frame.")
        // The semantic Label includes its decorative icon. Keep every title pixel below the actual icon.
        let region = CGRect(x: 0, y: 0, width: 1, height: (frame.maxY - iconFrame.maxY) / frame.height)
        XCTAssertGreaterThan(region.height, 0, "The complete title region must have height.")
        XCTAssertTrue(whole.contains(region), "The title region must be unclipped.")
        return region
    }

    private func canvasMedian(in image: CGImage) throws -> Int {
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
        var brightness: [Int] = []
        var nonopaque = 0
        for index in stride(from: 0, to: bytes.count, by: 4) {
            if bytes[index + 3] != 255 { nonopaque += 1 }
            brightness.append((Int(bytes[index]) + Int(bytes[index + 1]) + Int(bytes[index + 2])) / 3)
        }
        XCTAssertEqual(nonopaque, 0, "The actual rendered title canvas must be opaque.")
        brightness.sort()
        XCTAssertFalse(brightness.isEmpty)
        return brightness[brightness.count / 2]
    }
}
