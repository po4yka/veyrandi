#if os(iOS)
    import Foundation
    import SwiftUI
    import Testing
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    struct NativeEntityMarkTests {
        @Test(arguments: CategoryIcon.allCases)
        func everyCategoryIconHasABundledGlyph(_ icon: CategoryIcon) {
            #expect(UIImage(named: icon.rawValue, in: SummaryChip.glyphBundle, with: nil) != nil)
            #expect(SummaryChip.bundledGlyphs.contains(icon.rawValue))
        }

        @Test func aCategoryUsesItsOwnGlyphAndNotTheGenericOne() {
            let style = NativeEntityStyle(.category(.init(), .bus, .transport))
            #expect(style.glyph == "bus")
        }

        @Test func aSubscriptionWithoutACategoryHasItsOwnGlyphAndNoCategoryColor() {
            let style = NativeEntityStyle(.subscription(nil))
            #expect(style.glyph == "calendar-sync")
            #expect(style.color == .primary)
        }

        @Test func aSubscriptionWithACategoryKeepsItsGlyphAndTakesTheCategoryColor() {
            let style = NativeEntityStyle(.subscription(.subscriptions))
            #expect(style.glyph == "calendar-sync")
            #expect(style.color == OverviewColors.category(.subscriptions))
        }

        @Test func uncategorizedUsesTheDashedGlyphAndHiddenModeDoesNot() {
            #expect(NativeEntityStyle(.uncategorized).glyph == "circle-dashed")
            #expect(NativeEntityStyle(.uncategorized, hideCategory: true).glyph == "tag")
        }

        @Test func aStickerUsesTheAcceptedTiltAndShadow() {
            #expect(NativeStickerStyle.tilt.magnitude == 6)
            #expect(NativeStickerStyle.shadowOffset == 3)
            #expect(NativeStickerStyle.shadowOpacity == 0.28)
        }

        /// Writes the review gallery when a folder is named. It is evidence for a person, not a comparison.
        @MainActor @Test func renderTheGalleryForReview() throws {
            guard let folder = ProcessInfo.processInfo.environment["VEYRANDI_GALLERY"] else { return }
            for (name, scheme, language, size) in [
                ("light-en", ColorScheme.light, "en", DynamicTypeSize.large),
                ("dark-en", .dark, "en", .large),
                ("light-ru-xxl", .light, "ru", .xxLarge),
                ("dark-ru-ax3", .dark, "ru", .accessibility3),
            ] {
                let renderer = ImageRenderer(
                    content: NativeMarkGallery()
                        .environment(\.colorScheme, scheme)
                        .environment(\.locale, .init(identifier: language))
                        .environment(\.dynamicTypeSize, size))
                renderer.scale = 2
                let data = try #require(renderer.uiImage?.pngData())
                try data.write(to: URL(filePath: folder).appending(path: name + ".png"))
            }
        }
    }
#endif
