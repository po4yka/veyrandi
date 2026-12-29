import CoreGraphics
import ImageIO
import UIKit
import Vision
import XCTest

struct ShellRenderedContent {
    let description: XCUIElement
    let iconFrame: CGRect?
}

@MainActor
extension XCTestCase {
    func darkPixels(in frame: CGRect) throws -> Int {
        let screen = XCUIScreen.main.screenshot().image
        let scale = screen.scale
        let pixels = CGRect(
            x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
        let image = try XCTUnwrap(screen.cgImage?.cropping(to: pixels.integral), "The frame must have pixels.")
        var gray = [UInt8](repeating: 255, count: image.width * image.height)
        let drawn = gray.withUnsafeMutableBytes { buffer in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width, space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.none.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        XCTAssertTrue(drawn, "The frame must draw into a gray buffer.")
        return gray.filter { $0 < 128 }.count
    }

    func waitForShellCanvas(in element: XCUIElement, appearance: XCUIDevice.Appearance) async throws -> Bool {
        let initial = element.exists ? element.screenshot().image.cgImage.flatMap(ShellCanvas.read) : nil
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                guard element.exists, let image = element.screenshot().image.cgImage,
                    let sample = ShellCanvas.read(image), sample.nonopaque == 0
                else { return false }
                return appearance == .light ? sample.median > 200 : sample.median < 50
            }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        let screenshot = element.screenshot()
        let final = screenshot.image.cgImage.flatMap(ShellCanvas.read)
        let diagnostics = XCTAttachment(
            string: "element: \(element.identifier); requested: \(appearance.rawValue); "
                + "provider: \(XCUIDevice.shared.appearance.rawValue); initial: \(String(describing: initial)); "
                + "final: \(String(describing: final)); waiter: \(result.rawValue)")
        diagnostics.name = "Actual foreground canvas readiness"
        diagnostics.lifetime = .keepAlways
        add(diagnostics)
        let pixels = XCTAttachment(screenshot: screenshot)
        pixels.name = "Actual foreground canvas \(appearance.rawValue)"
        pixels.lifetime = .keepAlways
        add(pixels)
        return result == .completed
    }

    func shellRenderedContent(
        anchor: String, description: String, iconName: String, app: XCUIApplication, close: String? = nil
    ) throws -> ShellRenderedContent {
        var query = app.descendants(matching: .any).containing(.staticText, identifier: anchor)
            .containing(NSPredicate(format: "label == %@", description))
        if let close { query = query.containing(.button, identifier: close) }
        let candidates = query.allElementsBoundByAccessibilityElement
        var diagnostics: [String] = []
        var nearest: (element: XCUIElement, count: Int)?
        for candidate in candidates {
            let footer = candidate.staticTexts.matching(NSPredicate(format: "label == %@", description))
                .allElementsBoundByAccessibilityElement
            let snapshot = try candidate.snapshot()
            diagnostics.append(
                "container \(candidate.elementType) \(candidate.identifier) \(candidate.frame); "
                    + "description candidates: \(footer.map { "\($0.identifier) \($0.label) \($0.frame)" }); "
                    + "descendants: \(snapshot.allDescendants.count)")
            if footer.count == 1, snapshot.allDescendants.count < (nearest?.count ?? Int.max) {
                nearest = (candidate, snapshot.allDescendants.count)
            }
        }
        let attachment = XCTAttachment(string: diagnostics.joined(separator: "\n") + "\n" + query.debugDescription)
        attachment.name = "Native text container candidates \(anchor)"
        attachment.lifetime = .keepAlways
        add(attachment)
        let container = try XCTUnwrap(nearest?.element, "The selected title must have one native description.")
        let footer = container.staticTexts.matching(NSPredicate(format: "label == %@", description))
            .allElementsBoundByAccessibilityElement
        XCTAssertEqual(footer.count, 1, "The selected native container must have one complete description.")
        let icons = container.images.matching(
            NSPredicate(format: "identifier == %@ OR label == %@", iconName, iconName)
        )
        .allElementsBoundByAccessibilityElement
        let iconGeometry = XCTAttachment(string: "native icon frames: \(icons.map(\.frame))")
        iconGeometry.name = "Native decorative icon candidates \(anchor)"
        iconGeometry.lifetime = .keepAlways
        add(iconGeometry)
        XCTAssertLessThanOrEqual(
            icons.count, 1, "The selected native container must not have duplicate decorative icons.")
        return ShellRenderedContent(description: try XCTUnwrap(footer.first), iconFrame: icons.first?.frame)
    }

    func assertRenderedShellText(
        _ element: XCUIElement, iconFrame: CGRect?, equals title: String, language: String,
        appearance: XCUIDevice.Appearance, viewport: CGRect? = nil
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
        let iconPixels = iconFrame.map { ShellTextReading.pixelFrame($0, scale: screenshot.image.scale) }
        let geometry = XCTAttachment(
            string:
                "AX frame: \(element.frame); image size: \(screenshot.image.size); scale: \(screenshot.image.scale); "
                + "orientation: \(screenshot.image.imageOrientation.rawValue); pixels: "
                + "\(screenshot.image.cgImage?.width ?? 0)×\(screenshot.image.cgImage?.height ?? 0); "
                + "icon frame: \(String(describing: iconFrame)); "
                + "pixel frame: \(ShellTextReading.pixelFrame(frame, scale: screenshot.image.scale)); "
                + "pixel icon: \(String(describing: iconPixels)); "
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
        var titleRegion = try renderedTitleRegion(frame: frame, iconFrame: iconFrame, scale: screenshot.image.scale)
        if let viewport {
            let visibleRegion = try XCTUnwrap(
                ShellTextReading.visibleRegion(
                    framePixels: ShellTextReading.pixelFrame(frame, scale: screenshot.image.scale),
                    viewportPixels: ShellTextReading.pixelFrame(viewport, scale: screenshot.image.scale)),
                "The complete phrase must have a nonempty recognition region inside the native viewport.")
            titleRegion = titleRegion.intersection(visibleRegion)
            _ = try XCTUnwrap(
                !titleRegion.isEmpty ? titleRegion : nil, "The visible title region must have pixels.")
            let visible = XCTAttachment(
                string: "native viewport: \(viewport); display-normalized visible ROI: \(titleRegion); "
                    + "original PNG orientation: \(screenshot.image.imageOrientation.rawValue)")
            visible.name = "Visible native text recognition region"
            visible.lifetime = .keepAlways
            add(visible)
        }
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let sample = try XCTUnwrap(ShellCanvas.read(image), "The actual rendered text pixels must be readable.")
        XCTAssertEqual(sample.nonopaque, 0, "The actual rendered title canvas must be opaque.")
        let median = sample.median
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
        let crop = try renderedTitlePixelCrop(
            image, region: titleRegion, orientation: screenshot.image.imageOrientation, scale: screenshot.image.scale)
        let lines = try NativeExactValuePixels.observedText(
            in: crop.image, orientation: crop.orientation, source: screenshot.image, request: request
        ).observations.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
        let observations = lines.compactMap { observation in
            observation.topCandidates(1).first.map {
                ShellTextReading.Line(text: $0.string, bounds: observation.boundingBox)
            }
        }
        let text = ShellTextReading.reading(observations)
        let raw = XCTAttachment(
            string: "native OCR: \(observations.map { "\($0.text) \($0.bounds)" }); semantic reading: \(text)")
        raw.name = "Raw native OCR observations and semantic reading"
        raw.lifetime = .keepAlways
        add(raw)
        XCTAssertEqual(
            ShellTextReading.commaSpacing(text), ShellTextReading.commaSpacing(title.lowercased()),
            "The actual title pixels must contain the complete phrase without truncation.")
    }

    private func renderedTitlePixelCrop(
        _ image: CGImage, region: CGRect, orientation: UIImage.Orientation, scale: CGFloat
    ) throws -> (image: CGImage, orientation: CGImagePropertyOrientation) {
        let observedOrientation = try recognitionOrientation(orientation)
        let raw: CGRect?
        switch observedOrientation {
        case .up, .down, .left, .right:
            raw = ShellTextReading.nativePixelCrop(
                region: region, width: image.width, height: image.height, orientation: observedOrientation)
        default:
            raw = ShellTextReading.recognitionCrop(
                region: region, rasterSize: CGSize(width: image.width, height: image.height),
                orientation: observedOrientation)
        }
        let rectangle = try XCTUnwrap(
            raw, "The measured native title region must contain complete pixels inside the actual raster.")
        let cropped = try XCTUnwrap(image.cropping(to: rectangle), "The native title pixel crop must exist.")
        XCTAssertEqual(cropped.width, Int(rectangle.width)); XCTAssertEqual(cropped.height, Int(rectangle.height))
        let geometry = XCTAttachment(
            string: "normalized display ROI: \(region); raw raster: \(image.width)x\(image.height); "
                + "raw top-left crop: \(rectangle); derived pixels: \(cropped.width)x\(cropped.height); "
                + "native orientation: \(orientation.rawValue); Vision orientation: \(observedOrientation.rawValue)")
        geometry.name = "Derived native title pixel crop geometry"
        geometry.lifetime = .keepAlways; add(geometry)
        let pixels = XCTAttachment(image: UIImage(cgImage: cropped, scale: scale, orientation: orientation))
        pixels.name = "Derived native title ROI pixel crop"
        pixels.lifetime = .keepAlways; add(pixels)
        return (cropped, observedOrientation)
    }

    private func renderedTitleRegion(frame: CGRect, iconFrame: CGRect?, scale: CGFloat) throws -> CGRect {
        XCTAssertGreaterThan(scale, 0, "The actual screenshot must define a positive pixel scale.")
        XCTAssertGreaterThan(frame.width, 0)
        XCTAssertGreaterThan(frame.height, 0)
        let pixels = ShellTextReading.pixelFrame(frame, scale: scale)
        XCTAssertGreaterThan(pixels.width, 0)
        XCTAssertGreaterThan(pixels.height, 0)
        let whole = CGRect(x: 0, y: 0, width: 1, height: 1)
        guard let iconFrame, !iconFrame.isEmpty else { return whole }
        XCTAssertFalse(iconFrame.isInfinite, "The actual decorative icon geometry must be finite.")
        let iconPixels = ShellTextReading.pixelFrame(iconFrame, scale: scale)
        if !pixels.intersects(iconPixels) { return whole }
        XCTAssertTrue(
            pixels.contains(iconPixels), "A decorative icon must not partly overlap the complete text pixels.")
        let region = CGRect(x: 0, y: 0, width: 1, height: (pixels.maxY - iconPixels.maxY) / pixels.height)
        XCTAssertGreaterThan(region.height, 0, "The complete title region must have height.")
        XCTAssertTrue(whole.contains(region), "The title region must be unclipped.")
        return region
    }

}

private enum ShellCanvas {
    struct Sample {
        let median: Int
        let nonopaque: Int
    }

    static func read(_ image: CGImage) -> Sample? {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let rendered = bytes.withUnsafeMutableBytes { buffer in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard rendered else { return nil }
        var brightness: [Int] = []
        var nonopaque = 0
        for index in stride(from: 0, to: bytes.count, by: 4) {
            if bytes[index + 3] != 255 { nonopaque += 1 }
            brightness.append((Int(bytes[index]) + Int(bytes[index + 1]) + Int(bytes[index + 2])) / 3)
        }
        brightness.sort()
        return Sample(median: brightness[brightness.count / 2], nonopaque: nonopaque)
    }
}
