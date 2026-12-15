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
        @Test("The gallery exposes each pattern and restarts a canceled preview in playback")
        func galleryAccessibility() async throws {
            _ = NSApplication.shared
            let host = NSHostingView(rootView: ThinkingOrbGallery())
            let window = NSWindow(
                contentRect: CGRect(x: 0, y: 0, width: 600, height: 1400),
                styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host
            defer { window.close() }

            func element(_ key: String, showing text: String? = nil) async throws -> any NSAccessibilityProtocol {
                let deadline = ContinuousClock.now.advanced(by: .seconds(3))
                var match: (any NSAccessibilityProtocol)?
                repeat {
                    if let item = galleryElements(host)[key] {
                        let labels = [
                            item.accessibilityTitle(), item.accessibilityLabel(), item.accessibilityValue() as? String,
                        ]
                        if text == nil || labels.contains(text) {
                            match = item
                            break
                        }
                    }
                    await Task.yield()
                } while ContinuousClock.now < deadline
                let keys = galleryElements(host).keys.sorted()
                return try #require(match, "Expected \(key) showing \(text ?? "any text"). Found \(keys)")
            }

            let playback = try await element("orb.playback", showing: "Pause")
            let initial = galleryElements(host)
            for state in ThinkingOrbState.allCases {
                #expect(initial["orb.pattern.\(state.rawValue)"] != nil)
            }
            try #require(playback.accessibilityPerformPress())
            _ = try await element("orb.playback", showing: "Play")
            let cancel = try await element("orb.cancel")
            try #require(cancel.accessibilityPerformPress())
            _ = try await element("orb.outcome", showing: "Preview canceled")
            #expect(galleryElements(host)["orb.cancel"] == nil)
            let restart = try await element("orb.restart")
            try #require(restart.accessibilityPerformPress())
            _ = try await element("orb.playback", showing: "Pause")
            _ = try await element("orb.cancel")
            #expect(galleryElements(host)["orb.outcome"] == nil)
        }

        private func galleryElements(_ host: NSView) -> [String: any NSAccessibilityProtocol] {
            host.layoutSubtreeIfNeeded()
            var result: [String: any NSAccessibilityProtocol] = [:]
            var pending: [Any] = [host]
            var visited = Set<ObjectIdentifier>()
            while let next = pending.popLast() {
                guard let item = next as? any NSAccessibilityProtocol, visited.insert(ObjectIdentifier(item)).inserted
                else { continue }
                if let key = item.accessibilityIdentifier() { result[key] = item }
                pending.append(contentsOf: item.accessibilityChildren() ?? [])
            }
            return result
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
