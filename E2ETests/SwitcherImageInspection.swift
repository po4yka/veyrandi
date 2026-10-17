import CoreGraphics
import ImageIO
import SwiftUI
import Vision
import XCTest

/// Reads text and rendered pixels from a real system app-switcher card, without a hosted view or a baseline image.
struct SwitcherImageInspection {
    typealias PixelResult = (backgroundAlpha: UInt8, deviations: Int)
    private static let normalizedCornerRadius: CGFloat = 124.375 / 826

    let image: CGImage
    let text: [VNRecognizedTextObservation]

    init(image: CGImage, orientation: CGImagePropertyOrientation = .up) throws {
        self.image = image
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
    func assertCover(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(phrases, ["Veyrandi"], "The app snapshot must show the app name only.", file: file, line: line)
        let name = try XCTUnwrap(text.first, "The cover must contain its app name.", file: file, line: line)
        let textBounds = CGRect(
            x: name.boundingBox.minX * CGFloat(image.width), y: (1 - name.boundingBox.maxY) * CGFloat(image.height),
            width: name.boundingBox.width * CGFloat(image.width),
            height: name.boundingBox.height * CGFloat(image.height)
        ).insetBy(dx: -4, dy: -4)
        let result = try Self.pixelResult(in: image, excluding: textBounds)
        XCTAssertEqual(result.backgroundAlpha, 255, "The rendered card must be opaque.", file: file, line: line)
        XCTAssertEqual(
            result.deviations, 0, "The cover must have a solid surface outside the app name.", file: file, line: line)
    }

    /// Uses the native continuous corner shape calibrated to the captured 826-pixel card contour. Its curved
    /// boundary excludes three pixels for antialiasing, without removing broad areas of white corner content.
    static func pixelResult(in image: CGImage, excluding textBounds: CGRect) throws -> PixelResult {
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
        let interior = CGRect(x: 0, y: 0, width: width, height: height).insetBy(dx: 4, dy: 4)
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        let radius = min(bounds.width, bounds.height) * normalizedCornerRadius
        let mask = Path(roundedRect: bounds, cornerRadius: radius, style: .continuous).cgPath
        let boundary = mask.copy(strokingWithWidth: 6, lineCap: .butt, lineJoin: .round, miterLimit: 10)
        let sample = (Int(interior.minY) * width + width / 2) * 4
        let background = Array(pixels[sample..<(sample + 4)])
        let deviations = countDeviations(
            pixels, width: width, background: background, interior: interior, mask: mask, boundary: boundary,
            excluding: textBounds)
        return (background[3], deviations)
    }

    private static func countDeviations(
        _ pixels: [UInt8], width: Int, background: [UInt8], interior: CGRect, mask: CGPath, boundary: CGPath,
        excluding textBounds: CGRect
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
                if textBounds.contains(point) { continue }
                if (0..<3).contains(where: { pixels[index + $0] != background[$0] }) {
                    count += 1
                }
            }
        }
        return count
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
