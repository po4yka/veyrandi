import CoreFoundation
import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Synchronization
import UIKit
import Vision
import XCTest

/// Reads a real system app-switcher card without a hosted app view or an application screenshot baseline.
struct SwitcherImageInspection {
    typealias PixelResult = (backgroundAlpha: UInt8, deviations: Int)
    private static let normalizedCornerRadius: CGFloat = 124.375 / 826

    let image: CGImage
    let text: [VNRecognizedTextObservation]
    let context: SwitcherCardContext?

    @MainActor
    init(
        image: CGImage, orientation: CGImagePropertyOrientation = .up, context: SwitcherCardContext? = nil
    ) throws {
        self.image = image
        self.context = context
        let measurement = try SwitcherImageRaster.copy(image, scale: 2)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: measurement, orientation: orientation).perform([request])
        self.text = request.results ?? []
        SwitcherImageDiagnostic.capture(
            original: image, measurement: measurement, baseline: text, revision: String(request.revision),
            orientation: orientation)
    }

    var phrases: [String] {
        cardText.compactMap { $0.topCandidates(1).first?.string }
    }

    /// The crop is rectangular, so a neighbouring card can show through its rounded corners. Text whose centre lies
    /// outside the card contour belongs to that card, not to this snapshot.
    private var cardText: [VNRecognizedTextObservation] {
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let radius = min(bounds.width, bounds.height) * Self.normalizedCornerRadius
        let mask = Path(roundedRect: bounds, cornerRadius: radius, style: .continuous).cgPath
        return text.filter {
            let box = $0.boundingBox
            return mask.contains(CGPoint(x: box.midX * bounds.width, y: (1 - box.midY) * bounds.height))
        }
    }

    /// Inspects the card's flat edges and interior, excluding only its rounded corners, a four-pixel boundary,
    /// and the bounds of the single allowed phrase. The boundary avoids crop rounding and edge antialiasing.
    /// The reviewed system decoration is compared exactly; none of its pixels are exempt.
    func assertCover(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(phrases, ["Veyrandi"], "The app snapshot must show the app name only.", file: file, line: line)
        let name = try XCTUnwrap(cardText.first, "The cover must contain its app name.", file: file, line: line)
        let textBounds = CGRect(
            x: name.boundingBox.minX * CGFloat(image.width), y: (1 - name.boundingBox.maxY) * CGFloat(image.height),
            width: name.boundingBox.width * CGFloat(image.width),
            height: name.boundingBox.height * CGFloat(image.height)
        ).insetBy(dx: -4, dy: -4)
        let decoration: CGImage?
        if context?.matchesReviewedM5(image: image) == true {
            decoration = try Self.reviewedDecoration(in: image)
        } else {
            decoration = nil
        }
        let result = try Self.pixelResult(in: image, excluding: textBounds, decoration: decoration)
        XCTAssertEqual(result.backgroundAlpha, 255, "The rendered card must be opaque.", file: file, line: line)
        XCTAssertEqual(
            result.deviations, 0, "The cover must have a solid surface outside the app name.", file: file, line: line)
    }

    /// Uses the native continuous corner shape calibrated to the captured 826-pixel card contour. Its curved
    /// boundary excludes three pixels for antialiasing, without removing broad areas of white corner content.
    static func pixelResult(
        in image: CGImage, excluding textBounds: CGRect, decoration: CGImage? = nil
    ) throws -> PixelResult {
        let width = image.width
        let height = image.height
        let pixels = try rgba(in: image)
        let expectedDecoration = try decoration.map { try rgba(in: $0) }
        if let decoration {
            XCTAssertEqual(decoration.width, 60)
            XCTAssertEqual(decoration.height, 25)
            guard decoration.width == 60 && decoration.height == 25 else {
                throw NSError(domain: "VeyrandiE2ETests.Decoration", code: 1)
            }
        }
        let interior = CGRect(x: 0, y: 0, width: width, height: height).insetBy(dx: 4, dy: 4)
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        let radius = min(bounds.width, bounds.height) * normalizedCornerRadius
        let mask = Path(roundedRect: bounds, cornerRadius: radius, style: .continuous).cgPath
        let boundary = mask.copy(strokingWithWidth: 6, lineCap: .butt, lineJoin: .round, miterLimit: 10)
        let sample = (Int(interior.minY) * width + width / 2) * 4
        let background = Array(pixels[sample..<(sample + 4)])
        let deviations = countDeviations(
            pixels, width: width, background: background, interior: interior, mask: mask, boundary: boundary,
            excluding: textBounds, decoration: expectedDecoration)
        return (background[3], deviations)
    }

    static func reviewedDecoration(in image: CGImage) throws -> CGImage {
        guard image.width == 614 && image.height == 820 else {
            throw NSError(domain: "VeyrandiE2ETests.Decoration", code: 2)
        }
        let pixels = try rgba(in: image)
        let sample = (4 * image.width + image.width / 2) * 4
        switch Array(pixels[sample..<(sample + 4)]) {
        case [255, 255, 255, 255]: return try reviewedDecoration()
        case [0, 0, 0, 255]:
            let additional = try reviewedAdditionalDarkDecoration()
            if try matchesDecoration(pixels, decoration: additional) { return additional }
            return try reviewedDecoration(dark: true)
        default: throw NSError(domain: "VeyrandiE2ETests.Decoration", code: 2)
        }
    }

    static func reviewedDecoration(dark: Bool = false) throws -> CGImage {
        let bundle = Bundle(for: ShellPrivacyCoverTests.self)
        let resource = dark ? "M5SwitcherIconCapDark" : "M5SwitcherIconCap"
        let url = try XCTUnwrap(bundle.url(forResource: resource, withExtension: "png"))
        return try XCTUnwrap(UIImage(contentsOfFile: url.path)?.cgImage)
    }

    static func reviewedAdditionalDarkDecoration() throws -> CGImage {
        let bundle = Bundle(for: ShellPrivacyCoverTests.self)
        let url = try XCTUnwrap(bundle.url(forResource: "M5SwitcherIconCapDarkAdditional", withExtension: "png"))
        return try XCTUnwrap(UIImage(contentsOfFile: url.path)?.cgImage)
    }

    private static func matchesDecoration(_ pixels: [UInt8], decoration: CGImage) throws -> Bool {
        guard decoration.width == 60 && decoration.height == 25 else {
            throw NSError(domain: "VeyrandiE2ETests.Decoration", code: 1)
        }
        let expected = try rgba(in: decoration)
        for row in 0..<25 {
            let actualStart = ((791 + row) * 614 + 278) * 4
            let expectedStart = row * 60 * 4
            let actualRow = pixels[actualStart..<(actualStart + 240)]
            let expectedRow = expected[expectedStart..<(expectedStart + 240)]
            if !actualRow.elementsEqual(expectedRow) { return false }
        }
        return true
    }

    fileprivate static func rgba(in image: CGImage) throws -> [UInt8] {
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        try pixels.withUnsafeMutableBytes { bytes in
            let context = CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            )
            let canvas = try XCTUnwrap(context)
            canvas.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return pixels
    }

    private static func countDeviations(
        _ pixels: [UInt8], width: Int, background: [UInt8], interior: CGRect, mask: CGPath, boundary: CGPath,
        excluding textBounds: CGRect, decoration: [UInt8]?
    ) -> Int {
        var count = 0
        for row in Int(interior.minY)..<Int(interior.maxY) {
            for column in Int(interior.minX)..<Int(interior.maxX) {
                let point = CGPoint(x: CGFloat(column) + 0.5, y: CGFloat(row) + 0.5)
                if !mask.contains(point) || boundary.contains(point) { continue }
                let index = (row * width + column) * 4
                if pixels[index + 3] != 255 {
                    count += 1
                    continue
                }
                // Compare every template pixel, including its background pixels. This rectangle is not exempt.
                if let decoration, (278..<338).contains(column), (791..<816).contains(row) {
                    let expected = ((row - 791) * 60 + column - 278) * 4
                    if (0..<4).contains(where: { pixels[index + $0] != decoration[expected + $0] }) {
                        count += 1
                    }
                    continue
                }
                if textBounds.contains(point) { continue }
                if (0..<3).contains(where: { pixels[index + $0] != background[$0] }) {
                    count += 1
                }
            }
        }
        return count
    }
}

/// Captured public geometry binds the reviewed system decoration to its observed portrait geometry.
struct SwitcherCardContext {
    let screen: CGRect
    let card: CGRect
    let imageScale: CGFloat
    let isPad: Bool
    let orientationUp: Bool

    func matchesReviewedM5(image: CGImage) -> Bool {
        isPad && orientationUp && imageScale == 2
            && screen == CGRect(x: 0, y: 0, width: 1032, height: 1376)
            && card == CGRect(x: 638.125, y: 145, width: 307.875, height: 410.5)
            && image.width == 614 && image.height == 820
    }
}

/// Records one runner-only comparison. OCR uses the first normalized result; pixel checks use the original image.
private enum SwitcherImageDiagnostic {
    private static let captured = Mutex(false)

    @MainActor
    static func capture(
        original: CGImage, measurement: CGImage, baseline: [VNRecognizedTextObservation], revision: String,
        orientation: CGImagePropertyOrientation
    ) {
        guard ProcessInfo.processInfo.environment["VEYRANDI_SWITCHER_IMAGE_DIAGNOSTIC"] == "1" else { return }
        let admitted = captured.withLock { value in
            guard !value else { return false }
            value = true
            return true
        }
        guard admitted else { return }
        XCTContext.runActivity(named: "Diagnostic only: original card image OCR representations") { activity in
            var facts = [
                "request orientation: \(orientation.rawValue)",
                describe("acceptance-nearest-2x", image: measurement, observations: baseline, revision: revision),
            ]
            do {
                facts.append(try read("original-after-acceptance", image: original, orientation: orientation))
                let copied = try SwitcherImageRaster.copy(original, scale: 1)
                facts.append(try read("rgba8-srgb-copy", image: copied, orientation: orientation))
                let decoded = try pngRoundTrip(copied)
                facts.append(try read("rgba8-srgb-png-round-trip", image: decoded, orientation: orientation))
                facts.append(try read("original-again", image: original, orientation: orientation))
            } catch {
                facts.append("Diagnostic stopped with error: " + String(describing: error))
            }
            let attachment = XCTAttachment(string: facts.joined(separator: "\n---\n"))
            attachment.name = "Original card OCR diagnostic; uniform nearest2x alone decides text acceptance"
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
    }

    private static func read(
        _ variant: String, image: CGImage, orientation: CGImagePropertyOrientation
    ) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
        return describe(variant, image: image, observations: request.results ?? [], revision: String(request.revision))
    }

    private static func describe(
        _ variant: String, image: CGImage, observations: [VNRecognizedTextObservation], revision: String
    ) -> String {
        let phrases = observations.compactMap { $0.topCandidates(1).first?.string }
        let identity = String(describing: Unmanaged.passUnretained(image).toOpaque())
        let provider = image.dataProvider.map { String(describing: Unmanaged.passUnretained($0).toOpaque()) } ?? "nil"
        let space = image.colorSpace?.name.map { String(describing: $0) } ?? "nil"
        return "variant: \(variant); request revision: \(revision); phrases: \(String(reflecting: phrases))\n"
            + "dimensions: \(image.width)x\(image.height); bits/component: \(image.bitsPerComponent); "
            + "bits/pixel: \(image.bitsPerPixel); stride: \(image.bytesPerRow); "
            + "alpha: \(image.alphaInfo.rawValue); bitmap: \(image.bitmapInfo.rawValue); color space: \(space)\n"
            + "image identity: \(identity); provider identity: \(provider)"
    }

    private static func pngRoundTrip(_ original: CGImage) throws -> CGImage {
        guard let data = CFDataCreateMutable(nil, 0),
            let destination = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)
        else { throw NSError(domain: "SwitcherImageDiagnostic.PNG", code: 1) }
        CGImageDestinationAddImage(destination, original, nil)
        guard CGImageDestinationFinalize(destination), CFDataGetLength(data) <= 8 * 1024 * 1024,
            let source = CGImageSourceCreateWithData(data, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
            image.width == original.width, image.height == original.height
        else { throw NSError(domain: "SwitcherImageDiagnostic.RoundTrip", code: 1) }
        return image
    }
}

/// Makes bounded uniform OCR inputs; callers retain the original image for all pixel checks.
private enum SwitcherImageRaster {
    static func copy(_ original: CGImage, scale: Int) throws -> CGImage {
        let area = original.width.multipliedReportingOverflow(by: original.height)
        let width = original.width.multipliedReportingOverflow(by: scale)
        let height = original.height.multipliedReportingOverflow(by: scale)
        let outputArea = width.partialValue.multipliedReportingOverflow(by: height.partialValue)
        let stride = width.partialValue.multipliedReportingOverflow(by: 4)
        guard [1, 2].contains(scale), original.width > 0, original.height > 0,
            !area.overflow, area.partialValue <= 2_097_152, !width.overflow, !height.overflow,
            !outputArea.overflow, outputArea.partialValue <= 8_388_608, !stride.overflow,
            let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: width.partialValue, height: height.partialValue,
                bitsPerComponent: 8, bytesPerRow: stride.partialValue, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        else { throw NSError(domain: "SwitcherImageDiagnostic.RGBA", code: 1) }
        context.interpolationQuality = .none
        context.draw(original, in: CGRect(x: 0, y: 0, width: width.partialValue, height: height.partialValue))
        guard let image = context.makeImage(), image.width == width.partialValue, image.height == height.partialValue
        else { throw NSError(domain: "SwitcherImageDiagnostic.Copy", code: 1) }
        return image
    }
}

/// Tests the screenshot checker itself. These synthetic pixels do not prove any installed-app privacy behavior.
@MainActor
final class SwitcherImageInspectionTests: XCTestCase {
    func testUniformOpaquePixelsHaveNoDeviation() throws {
        let result = try SwitcherImageInspection.pixelResult(in: fixture(), excluding: .zero)
        XCTAssertEqual(result.backgroundAlpha, 255)
        XCTAssertEqual(result.deviations, 0)
    }

    func testNontextPerimeterMarksAndTransparencyAreRejected() throws {
        let markers = [
            CGRect(x: 48, y: 6, width: 4, height: 4),
            CGRect(x: 48, y: 150, width: 4, height: 4),
            CGRect(x: 5, y: 78, width: 3, height: 4),
            CGRect(x: 92, y: 78, width: 3, height: 4),
        ]
        for marker in markers {
            let opaque = try SwitcherImageInspection.pixelResult(in: fixture(marker: marker), excluding: .zero)
            let transparent = try SwitcherImageInspection.pixelResult(
                in: fixture(marker: marker, transparent: true), excluding: .zero)
            XCTAssertGreaterThan(opaque.deviations, 0, "The flat perimeter must detect nontext glyph pixels.")
            XCTAssertGreaterThan(transparent.deviations, 0, "The flat perimeter must detect transparency.")
        }
    }

    func testObservedNativeCornerAntialiasingIsOutsideTheCoverInterior() throws {
        let points = [
            CGPoint(x: 53, y: 24), CGPoint(x: 49, y: 27), CGPoint(x: 44, y: 31),
            CGPoint(x: 31, y: 44), CGPoint(x: 27, y: 49), CGPoint(x: 24, y: 53),
            CGPoint(x: 31, y: 1751),
        ]
        for point in points {
            let image = try fixture(
                marker: CGRect(origin: point, size: CGSize(width: 1, height: 1)),
                width: 826, height: 1796, markerGray: 0.97)
            let result = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero)
            XCTAssertEqual(result.deviations, 0, "The measured native curved-edge pixel is outside the cover interior.")
        }
    }

    func testEveryPixelOfAValidCornerMarkIsRejected() throws {
        let image = try fixture(marker: CGRect(x: 50, y: 45, width: 4, height: 4), width: 826, height: 1796)
        let result = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero)
        XCTAssertEqual(result.deviations, 16, "All pixels of the mark inside the native continuous corner must count.")
    }

    func testReviewedSystemDecorationMatchesExactly() throws {
        let image = try decoratedFixture()
        let original = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero)
        XCTAssertEqual(original.deviations, 1239, "The unmodified checker must detect the observed icon cap.")
        let result = try inspectDecoration(image)
        XCTAssertEqual(result.backgroundAlpha, 255)
        XCTAssertEqual(result.deviations, 0)
    }

    func testChangedShiftedAndMissingDecorationAreRejected() throws {
        let changed = try decoratedFixture(marker: CGRect(x: 300, y: 805, width: 1, height: 1))
        let shifted = try decoratedFixture(shift: 1)
        let missing = try fixture(width: 614, height: 820)
        for image in [changed, shifted, missing] {
            XCTAssertGreaterThan(try inspectDecoration(image).deviations, 0)
        }
    }

    func testDecorationDoesNotHideNearbyInteriorOrTransparentPixels() throws {
        let markers = [
            CGRect(x: 260, y: 805, width: 2, height: 2),
            CGRect(x: 100, y: 400, width: 2, height: 2),
            CGRect(x: 300, y: 805, width: 2, height: 2),
        ]
        for marker in markers {
            XCTAssertGreaterThan(try inspectDecoration(decoratedFixture(marker: marker)).deviations, 0)
            XCTAssertGreaterThan(
                try inspectDecoration(decoratedFixture(marker: marker, transparent: true)).deviations, 0)
        }
    }

    func testDecorationRequiresExactCapturedProfile() throws {
        let image = try decoratedFixture()
        let profile = SwitcherCardContext(
            screen: CGRect(x: 0, y: 0, width: 1032, height: 1376),
            card: CGRect(x: 638.125, y: 145, width: 307.875, height: 410.5),
            imageScale: 2, isPad: true, orientationUp: true)
        XCTAssertTrue(profile.matchesReviewedM5(image: image))
        let phone = SwitcherCardContext(
            screen: CGRect(x: 0, y: 0, width: 402, height: 874), card: profile.card,
            imageScale: 3, isPad: false, orientationUp: true)
        XCTAssertFalse(phone.matchesReviewedM5(image: image))
        let shifted = SwitcherCardContext(
            screen: profile.screen, card: profile.card.offsetBy(dx: 1, dy: 0),
            imageScale: 2, isPad: true, orientationUp: true)
        XCTAssertFalse(shifted.matchesReviewedM5(image: image))
    }

    func testReviewedDarkSystemDecorationMatchesExactly() throws {
        for dark in [false, true] {
            let image = try decoratedFixture(dark: dark)
            let selected = try SwitcherImageInspection.reviewedDecoration(in: image)
            XCTAssertEqual(
                try SwitcherImageInspection.rgba(in: selected),
                try SwitcherImageInspection.rgba(in: SwitcherImageInspection.reviewedDecoration(dark: dark)))
            let result = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero, decoration: selected)
            XCTAssertEqual(result.backgroundAlpha, 255)
            XCTAssertEqual(result.deviations, 0)
        }
    }

    func testDarkDecorationChangesTransparencyAndUnknownCanvasAreRejected() throws {
        let images = [
            try decoratedFixture(shift: 1, dark: true),
            try fixture(width: 614, height: 820, backgroundGray: 0),
            try decoratedFixture(marker: CGRect(x: 300, y: 805, width: 1, height: 1), dark: true),
            try decoratedFixture(marker: CGRect(x: 260, y: 805, width: 2, height: 2), dark: true),
            try decoratedFixture(marker: CGRect(x: 100, y: 400, width: 2, height: 2), dark: true),
            try decoratedFixture(marker: CGRect(x: 300, y: 805, width: 1, height: 1), transparent: true, dark: true),
            try decoratedFixture(marker: CGRect(x: 100, y: 400, width: 2, height: 2), transparent: true, dark: true),
        ]
        for image in images {
            let decoration = try SwitcherImageInspection.reviewedDecoration(in: image)
            let result = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero, decoration: decoration)
            XCTAssertGreaterThan(result.deviations, 0)
        }
        XCTAssertThrowsError(
            try SwitcherImageInspection.reviewedDecoration(
                in: fixture(width: 614, height: 820, backgroundGray: 0.5)))
        XCTAssertThrowsError(try SwitcherImageInspection.reviewedDecoration(in: fixture(width: 1, height: 1)))
    }

    func testAdditionalDarkSystemDecorationMatchesExactly() throws {
        let image = try decoratedFixture(dark: true, additionalDark: true)
        let original = try SwitcherImageInspection.pixelResult(
            in: image, excluding: .zero, decoration: SwitcherImageInspection.reviewedDecoration(dark: true))
        XCTAssertEqual(original.deviations, 26, "The earlier dark reference must remain unchanged.")
        let selected = try SwitcherImageInspection.reviewedDecoration(in: image)
        XCTAssertEqual(
            try SwitcherImageInspection.rgba(in: selected),
            try SwitcherImageInspection.rgba(in: SwitcherImageInspection.reviewedAdditionalDarkDecoration()))
        let result = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero, decoration: selected)
        XCTAssertEqual(result.backgroundAlpha, 255)
        XCTAssertEqual(result.deviations, 0)
    }

    func testAdditionalDarkDecorationChangesRemainRejected() throws {
        let original = try SwitcherImageInspection.rgba(
            in: SwitcherImageInspection.reviewedAdditionalDarkDecoration())
        XCTAssertEqual(Array(original[0..<4]), [0, 0, 0, 255])
        let oneChannel = try decoratedFixture(
            marker: CGRect(x: 278, y: 791, width: 1, height: 1), dark: true, additionalDark: true,
            markerRGB: (1, 0, 0))
        let changedPixels = try SwitcherImageInspection.rgba(in: oneChannel)
        let changedIndex = (791 * 614 + 278) * 4
        XCTAssertEqual(Array(changedPixels[changedIndex..<(changedIndex + 4)]), [1, 0, 0, 255])
        let images = [
            oneChannel,
            try decoratedFixture(shift: 1, dark: true, additionalDark: true),
            try fixture(width: 614, height: 820, backgroundGray: 0),
            try decoratedFixture(
                marker: CGRect(x: 300, y: 805, width: 1, height: 1), dark: true, additionalDark: true),
            try decoratedFixture(
                marker: CGRect(x: 260, y: 805, width: 1, height: 1), dark: true, additionalDark: true),
            try decoratedFixture(
                marker: CGRect(x: 100, y: 400, width: 1, height: 1), dark: true, additionalDark: true),
            try decoratedFixture(
                marker: CGRect(x: 300, y: 805, width: 1, height: 1), transparent: true,
                dark: true, additionalDark: true),
        ]
        for image in images {
            let selected = try SwitcherImageInspection.reviewedDecoration(in: image)
            let result = try SwitcherImageInspection.pixelResult(in: image, excluding: .zero, decoration: selected)
            XCTAssertGreaterThan(result.deviations, 0)
        }
    }

    private func inspectDecoration(_ image: CGImage) throws -> SwitcherImageInspection.PixelResult {
        try SwitcherImageInspection.pixelResult(
            in: image, excluding: .zero, decoration: SwitcherImageInspection.reviewedDecoration())
    }

    private func decoratedFixture(
        shift: Int = 0, marker: CGRect? = nil, transparent: Bool = false, dark: Bool = false,
        additionalDark: Bool = false, markerRGB: (UInt8, UInt8, UInt8)? = nil
    ) throws -> CGImage {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        var pixels = [UInt8](repeating: 255, count: 614 * 820 * 4)
        if dark {
            for index in stride(from: 0, to: pixels.count, by: 4) {
                pixels.replaceSubrange(index..<(index + 4), with: [0, 0, 0, 255])
            }
        }
        let resource =
            try additionalDark
            ? SwitcherImageInspection.reviewedAdditionalDarkDecoration()
            : SwitcherImageInspection.reviewedDecoration(dark: dark)
        let decoration = try SwitcherImageInspection.rgba(in: resource)
        // Both buffers use top-row coordinates, matching the reviewed PNG and the pixel checker.
        for row in 0..<25 {
            let destination = ((791 + row) * 614 + 278 + shift) * 4
            let source = row * 60 * 4
            pixels.replaceSubrange(destination..<(destination + 60 * 4), with: decoration[source..<(source + 60 * 4)])
        }
        if let marker {
            let gray: UInt8 = dark && !transparent ? 255 : 0
            let color = markerRGB ?? (gray, gray, gray)
            for row in Int(marker.minY)..<Int(marker.maxY) {
                for column in Int(marker.minX)..<Int(marker.maxX) {
                    let index = (row * 614 + column) * 4
                    pixels.replaceSubrange(
                        index..<(index + 4), with: [color.0, color.1, color.2, transparent ? 0 : 255])
                }
            }
        }
        let provider = try XCTUnwrap(CGDataProvider(data: Data(pixels) as CFData))
        return try XCTUnwrap(
            CGImage(
                width: 614, height: 820, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 614 * 4, space: space,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
                    .union(.byteOrder32Big), provider: provider, decode: nil, shouldInterpolate: false,
                intent: .defaultIntent))
    }

    private func fixture(
        marker: CGRect? = nil, transparent: Bool = false, width: Int = 100, height: Int = 160,
        markerGray: CGFloat = 0, backgroundGray: CGFloat = 1
    ) throws -> CGImage {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        let canvas = try XCTUnwrap(context)
        canvas.setFillColor(CGColor(gray: backgroundGray, alpha: 1))
        canvas.fill(CGRect(x: 0, y: 0, width: width, height: height))
        if let marker {
            if transparent {
                canvas.clear(marker)
            } else {
                canvas.setFillColor(CGColor(gray: markerGray, alpha: 1))
                canvas.fill(marker)
            }
        }
        return try XCTUnwrap(canvas.makeImage())
    }
}
