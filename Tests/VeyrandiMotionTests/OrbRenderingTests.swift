import SwiftUI
import Testing
@testable import VeyrandiUI

@Suite("Native orb view boundary")
@MainActor
struct OrbRenderingTests {
    @Test("Every inactive pattern renders at its requested size", arguments: ThinkingOrbState.allCases)
    func render(state: ThinkingOrbState) throws {
        for size in ThinkingOrbSize.allCases {
            let renderer = ImageRenderer(content: ThinkingOrb(state: state, size: size, isActive: false))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            #expect(image.width == Int(size.points * 2))
            #expect(image.height == Int(size.points * 2))
            let bytes = try #require(image.dataProvider?.data)
            #expect(CFDataGetLength(bytes) > 0)
        }
    }

    @Test("Narrow and large-text status rows grow without fixed-height clipping")
    func adaptiveStatus() throws {
        let label = LocalizedStringResource(
            "Processing the selected records. You can cancel this operation.",
            bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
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

    @Test("Status without Cancel renders and required strings have Russian translations")
    func localizedStatus() throws {
        let label = LocalizedStringResource(
            "Processing preview", locale: Locale(identifier: "ru"),
            bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
        #expect(String(localized: label) == "Обработка примера")
        let cancel = LocalizedStringResource(
            "Cancel", locale: Locale(identifier: "ru"),
            bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
        #expect(String(localized: cancel) == "Отменить")
        let row = ThinkingOrbStatusRow(state: .breathing, label: label, isActive: false)
        let renderer = ImageRenderer(content: row.environment(\.locale, Locale(identifier: "ru")).frame(width: 335))
        #expect(renderer.cgImage != nil)
    }
}
