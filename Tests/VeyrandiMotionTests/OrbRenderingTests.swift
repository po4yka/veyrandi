#if os(macOS) && DEBUG
    import AppKit
#endif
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
            let line = OrbLine(
                start: point, end: OrbPoint(horizontal: 0.8, vertical: 0, depth: 0), opacity: 0.8,
                visibility: visibility)
            let dot = OrbDot(point: point, radius: 1.2, opacity: 0.8, visibility: visibility)
            for frame in [OrbFrame(dots: [dot], lines: []), OrbFrame(dots: [], lines: [line])] {
                let image = try pixels(OrbDrawing(frame: frame, size: .regular).frame(width: 64, height: 64))
                #expect((image.drawn > 0) == (visibility > 0))
            }
        }
    }

    @Test("Every inactive pattern renders at its requested size", arguments: ThinkingOrbState.allCases)
    func render(state: ThinkingOrbState) throws {
        for size in ThinkingOrbSize.allCases {
            let image = try pixels(ThinkingOrb(state: state, size: size, isActive: false), scale: 2)
            #expect(image.width == Int(size.points * 2))
            #expect(image.height == Int(size.points * 2))
            #expect(image.drawn >= 20)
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

    #if os(macOS) && DEBUG
        @Test("A short gallery window can scroll to the last pattern and a tall one fits the full list")
        func galleryScrolling() throws {
            _ = NSApplication.shared
            let host = NSHostingView(rootView: ThinkingOrbGallery())
            let window = NSWindow(
                contentRect: CGRect(x: 0, y: 0, width: 600, height: 240),
                styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host
            defer { window.close() }
            host.layoutSubtreeIfNeeded()
            let scroll = try #require(scrollView(in: host))
            let document = try #require(scroll.documentView)
            let height = document.bounds.height
            #expect(height >= CGFloat(ThinkingOrbState.allCases.count) * ThinkingOrbSize.regular.points)
            #expect(height > scroll.documentVisibleRect.height)
            document.scrollToVisible(NSRect(x: 0, y: height - 1, width: 1, height: 1))
            #expect(scroll.documentVisibleRect.maxY >= height - 1)
            window.setContentSize(NSSize(width: 600, height: height + 100))
            host.layoutSubtreeIfNeeded()
            #expect(scroll.documentVisibleRect.height >= document.bounds.height - 1)
        }

        private func scrollView(in view: NSView) -> NSScrollView? {
            if let scroll = view as? NSScrollView { return scroll }
            for child in view.subviews {
                if let scroll = scrollView(in: child) { return scroll }
            }
            return nil
        }
    #endif

    @Test("The production catalog contains no test or development preview strings")
    func productionCatalog() {
        let keys = [
            "Processing the selected records. You can cancel this operation.", "Processing preview",
            "Development preview only", "Restart preview", "Preview canceled", "Working", "Shaping",
        ]
        for key in keys {
            let resource = LocalizedStringResource(
                String.LocalizationValue(key), locale: Locale(identifier: "ru"),
                bundle: .atURL(Bundle.veyrandiUI.bundleURL))
            #expect(String(localized: resource) == key)
        }
    }

    @Test("Status without Cancel renders and Cancel has a Russian translation")
    func localizedStatus() throws {
        let cancel = LocalizedStringResource(
            "Cancel", locale: Locale(identifier: "ru"),
            bundle: .atURL(Bundle.veyrandiUI.bundleURL))
        #expect(String(localized: cancel) == "Отменить")
        let row = ThinkingOrbStatusRow(state: .breathing, label: "Обработка примера", isActive: false)
        let renderer = ImageRenderer(content: row.environment(\.locale, Locale(identifier: "ru")).frame(width: 335))
        #expect(renderer.cgImage != nil)
    }

    private func pixels(_ view: some View, scale: CGFloat = 1) throws -> (width: Int, height: Int, drawn: Int) {
        var bitmap: CGContext?
        ImageRenderer(content: view).render(rasterizationScale: scale) { size, draw in
            let width = Int(ceil(size.width * scale))
            let height = Int(ceil(size.height * scale))
            guard
                let context = CGContext(
                    data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                    space: nil, bitmapInfo: CGBitmapInfo(alpha: .alphaOnly))
            else { return }
            context.clear(CGRect(x: 0, y: 0, width: width, height: height))
            context.scaleBy(x: scale, y: scale)
            draw(context)
            bitmap = context
        }
        let context = try #require(bitmap)
        let data = try #require(context.data)
        let alpha = Data(bytes: data, count: context.bytesPerRow * context.height)
        return (context.width, context.height, alpha.count { $0 > 16 })
    }
}
