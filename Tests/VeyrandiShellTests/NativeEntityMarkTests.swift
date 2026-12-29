#if os(iOS)
    import Foundation
    import SwiftUI
    import Testing
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiPresentation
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
            #expect(style.glyph == "refresh-cw")
            #expect(style.disc != OverviewColors.category(.subscriptions))
        }

        @Test func aSubscriptionWithACategoryKeepsItsGlyphAndTakesTheCategoryColor() {
            let style = NativeEntityStyle(.subscription(.subscriptions))
            #expect(style.glyph == "refresh-cw")
            #expect(style.disc == OverviewColors.category(.subscriptions))
        }

        @MainActor @Test(arguments: ["U", "Q", "Ё", "楽"])
        func aLetterIsInTheCenterOfItsFrame(_ letter: String) {
            let ink = NativeServiceGlyph.outline(ofLetter: letter).boundingRect
            #expect(ink.width > 1 && ink.height > 1)
            #expect(abs(ink.midX - 12) < 0.1 && abs(ink.midY - 12) < 0.1)
        }

        @MainActor @Test func eachServiceHasADrawnMarkOrALetter() {
            let drawn = NativeServiceCatalog.all.filter { $0.mark != nil }
            #expect(!drawn.isEmpty)
            #expect(ServiceMarks.outline(NativeServiceGlyph.letterFrame) != nil)
            for brand in drawn {
                #expect(brand.mark.flatMap(ServiceMarks.outline) != nil, "\(brand.id)")
            }
            for brand in NativeServiceCatalog.all where brand.mark == nil {
                #expect(NativeServiceGlyph.letter(brand.name) != "?", "\(brand.id)")
            }
        }

        @Test func aSubscriptionOfAServiceHasTheMarkOfTheService() throws {
            let brand = try #require(NativeServiceCatalog.brand("netflix"))
            #expect(NativeEntityStyle(.subscription(nil, service: brand)).service == brand)
            #expect(NativeEntityStyle(.subscription(nil)).service == nil)
            #expect(
                SummaryChip(kind: .subscription(color: nil, service: brand), name: "Home").style.service == brand)
        }

        @Test func uncategorizedAsksAQuestionAndHiddenModeDoesNot() {
            #expect(NativeEntityStyle(.uncategorized).glyph == "circle-question-mark")
            #expect(NativeEntityStyle(.uncategorized, hideCategory: true).glyph == "tag")
        }

        @Test func incomeAndATransferHaveDifferentGlyphs() {
            #expect(NativeEntityStyle(.income).glyph != NativeEntityStyle(.transfer).glyph)
        }

        @Test func aStickerUsesTheAcceptedTiltAndShadow() {
            #expect(NativeStickerStyle.tilt.magnitude == 6)
            #expect(NativeStickerStyle.shadowOffset == 3)
            #expect(NativeStickerStyle.shadowOpacity == 0.28)
        }

        @MainActor @Test func renderTheGalleryForReview() throws {
            guard let folder = ProcessInfo.processInfo.environment["VEYRANDI_GALLERY"] else { return }
            for (name, scheme, language, size) in [
                ("light-en", ColorScheme.light, "en", DynamicTypeSize.large),
                ("dark-en", .dark, "en", .large),
                ("light-ru-xxl", .light, "ru", .xxLarge),
                ("dark-ru-ax3", .dark, "ru", .accessibility3),
            ] {
                let renderer = ImageRenderer(
                    content: try NativeMarkGallery.fixture()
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
