#if os(macOS)
    import AppKit
    import SwiftUI
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    @MainActor struct NativeEntityMarkMacTests {
        private static let identities: [NativeEntityIdentity] = [
            .category(.init(), .bus, .transport), .income, .uncategorized, .transfer, .subscription(.subscriptions),
            .subscription(nil),
        ]

        @Test func eachMarkGlyphIsInThePresentationBundle() {
            let glyphs =
                Self.identities.map { NativeEntityStyle($0).glyph }
                + CategoryIcon.allCases.map { NativeEntityStyle(.category(.init(), $0, .housing)).glyph }
                + [NativeEntityStyle(.uncategorized, hideCategory: true).glyph]
            for glyph in Set(glyphs) {
                #expect(Bundle.presentation.image(forResource: glyph) != nil, "The glyph \(glyph) is missing.")
            }
        }

        @Test(arguments: [
            (NativeEntityMark.Form.tile, 40), (.lead, 56), (.ring, 40), (.disc, 30),
        ])
        func eachFormHasItsSize(form: NativeEntityMark.Form, side: Int) throws {
            let render = try PresentationRender(NativeEntityMark(identity: .income, form: form))
            #expect(render.width == side)
            #expect(render.height == side)
            #expect(render.pixels.contains { $0 > 0 })
        }

        @Test(arguments: [NativeEntityMark.Form.tile, .lead, .ring, .disc])
        func hiddenAmountsShowTheSameMarkForEachIdentity(form: NativeEntityMark.Form) throws {
            for identity in Self.identities {
                _ = try PresentationRender(NativeEntityMark(identity: identity, form: form))
            }
            let first = NativeEntityMark(identity: .income, form: form).environment(\.amountsHidden, true)
            _ = try PresentationRender(first)
            let hidden = try Self.identities.map {
                try PresentationRender(NativeEntityMark(identity: $0, form: form).environment(\.amountsHidden, true))
            }
            #expect(Set(hidden.map(\.pixels)).count == 1)
            let shown = try Self.identities.map { try PresentationRender(NativeEntityMark(identity: $0, form: form)) }
            #expect(Set(shown.map(\.pixels)).count > 1)
        }
    }
#endif
