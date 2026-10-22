import CoreGraphics
import ImageIO
import SwiftUI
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

    init(
        image: CGImage, orientation: CGImagePropertyOrientation = .up, context: SwitcherCardContext? = nil
    ) throws {
        self.image = image
        self.context = context
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
        self.text = request.results ?? []
    }

    var phrases: [String] {
        text.compactMap { $0.topCandidates(1).first?.string }
    }

    /// Inspects the card's flat edges and interior, excluding only its rounded corners, a four-pixel boundary,
    /// and the bounds of the single allowed phrase. The boundary avoids crop rounding and edge antialiasing.
    /// The reviewed system decoration is compared exactly; none of its pixels are exempt.
    func assertCover(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(phrases, ["Veyrandi"], "The app snapshot must show the app name only.", file: file, line: line)
        let name = try XCTUnwrap(text.first, "The cover must contain its app name.", file: file, line: line)
        let textBounds = CGRect(
            x: name.boundingBox.minX * CGFloat(image.width), y: (1 - name.boundingBox.maxY) * CGFloat(image.height),
            width: name.boundingBox.width * CGFloat(image.width),
            height: name.boundingBox.height * CGFloat(image.height)
        ).insetBy(dx: -4, dy: -4)
        let decoration: CGImage?
        if context?.matchesReviewedM5(image: image) == true {
            decoration = try Self.reviewedDecoration()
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

    static func reviewedDecoration() throws -> CGImage {
        let bundle = Bundle(for: ShellPrivacyCoverTests.self)
        let url = try XCTUnwrap(bundle.url(forResource: "M5SwitcherIconCap", withExtension: "png"))
        return try XCTUnwrap(UIImage(contentsOfFile: url.path)?.cgImage)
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
                // Compare every template pixel, including its white pixels. This rectangle is not exempt.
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

/// Captured public geometry binds the reviewed system decoration to its observed light portrait profile.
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

    private func inspectDecoration(_ image: CGImage) throws -> SwitcherImageInspection.PixelResult {
        try SwitcherImageInspection.pixelResult(
            in: image, excluding: .zero, decoration: SwitcherImageInspection.reviewedDecoration())
    }

    private func decoratedFixture(
        shift: Int = 0, marker: CGRect? = nil, transparent: Bool = false
    ) throws -> CGImage {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        var pixels = [UInt8](repeating: 255, count: 614 * 820 * 4)
        let decoration = try SwitcherImageInspection.rgba(in: SwitcherImageInspection.reviewedDecoration())
        // Both buffers use top-row coordinates, matching the reviewed PNG and the pixel checker.
        for row in 0..<25 {
            let destination = ((791 + row) * 614 + 278 + shift) * 4
            let source = row * 60 * 4
            pixels.replaceSubrange(destination..<(destination + 60 * 4), with: decoration[source..<(source + 60 * 4)])
        }
        if let marker {
            for row in Int(marker.minY)..<Int(marker.maxY) {
                for column in Int(marker.minX)..<Int(marker.maxX) {
                    let index = (row * 614 + column) * 4
                    pixels.replaceSubrange(index..<(index + 4), with: [0, 0, 0, transparent ? 0 : 255])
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
        markerGray: CGFloat = 0
    ) throws -> CGImage {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        let canvas = try XCTUnwrap(context)
        canvas.setFillColor(CGColor(gray: 1, alpha: 1))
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
