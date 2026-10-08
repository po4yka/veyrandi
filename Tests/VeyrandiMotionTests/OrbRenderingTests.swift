import SwiftUI
import Testing
@testable import VeyrandiUI

@Suite("Native orb view boundary")
@MainActor
struct OrbRenderingTests {
    @Test("The production Canvas fully fades transient dots and edges")
    func transientDrawing() throws {
        for visibility in [0.0, 1.0] {
            let point = OrbPoint(horizontal: 0, vertical: 0, depth: 0)
            let frame = OrbFrame(
                dots: [OrbDot(point: point, radius: 1.2, opacity: 0.8, visibility: visibility)],
                lines: [
                    OrbLine(
                        start: point, end: OrbPoint(horizontal: 0.8, vertical: 0, depth: 0), opacity: 0.8,
                        visibility: visibility)
                ])
            let renderer = ImageRenderer(
                content: OrbDrawing(frame: frame, size: .regular)
                    .frame(width: 64, height: 64))
            let pixels = try drawnPixels(#require(renderer.cgImage))
            #expect(visibility == 0 ? pixels == 0 : pixels > 0)
        }
    }

    @Test("Every inactive pattern renders at its requested size", arguments: ThinkingOrbState.allCases)
    func render(state: ThinkingOrbState) throws {
        for size in ThinkingOrbSize.allCases {
            let renderer = ImageRenderer(content: ThinkingOrb(state: state, size: size, isActive: false))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            #expect(image.width == Int(size.points * 2))
            #expect(image.height == Int(size.points * 2))
            #expect(try drawnPixels(image) >= 20)
        }
    }

    @Test("Narrow and large-text status rows grow without fixed-height clipping")
    func adaptiveStatus() throws {
        let label = LocalizedStringResource(
            stringLiteral: "Processing the selected records. You can cancel this operation.")
        let row = ThinkingOrbStatusRow(state: .searching, label: label, isActive: false) {}
        let wide = ImageRenderer(content: row.frame(width: 600))
        let narrow = ImageRenderer(content: row.frame(width: 180))
        let large = ImageRenderer(content: row.environment(\.dynamicTypeSize, .accessibility3).frame(width: 335))
        let wideImage = try #require(wide.cgImage)
        let narrowImage = try #require(narrow.cgImage)
        let largeImage = try #require(large.cgImage)
        #expect(narrowImage.height > wideImage.height)
        #expect(largeImage.height > wideImage.height)
    }

    @Test("The production catalog contains no test or development preview strings")
    func productionCatalog() {
        let keys = [
            "Processing the selected records. You can cancel this operation.", "Processing preview",
            "Development preview only", "Restart preview", "Preview canceled", "Working", "Shaping",
        ]
        for key in keys {
            let resource = LocalizedStringResource(
                String.LocalizationValue(key), locale: Locale(identifier: "ru"),
                bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
            #expect(String(localized: resource) == key)
        }
    }

    @Test("Status without Cancel renders and Cancel has a Russian translation")
    func localizedStatus() throws {
        let cancel = LocalizedStringResource(
            "Cancel", locale: Locale(identifier: "ru"),
            bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
        #expect(String(localized: cancel) == "Отменить")
        let row = ThinkingOrbStatusRow(state: .breathing, label: "Обработка примера", isActive: false)
        let renderer = ImageRenderer(content: row.environment(\.locale, Locale(identifier: "ru")).frame(width: 335))
        #expect(renderer.cgImage != nil)
    }

    /// Counts pixels with visible coverage. An empty Canvas has none.
    private func drawnPixels(_ image: CGImage) throws -> Int {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(
                CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        return stride(from: 3, to: bytes.count, by: 4).filter { bytes[$0] > 16 }.count
    }
}
