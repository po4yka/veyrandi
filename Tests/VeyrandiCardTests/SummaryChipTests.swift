import SwiftUI
import Testing
import VeyrandiCore
import VeyrandiUI

@Suite("Summary chip style")
struct SummaryChipTests {
    private static let color = Color(red: 0.49, green: 0.36, blue: 0.26)

    private static func category(glyph: String?) -> SummaryChip {
        SummaryChip(kind: .category(EntityID(), color: color), name: "Housing", glyph: glyph)
    }

    @Test("A category with a bundled glyph uses it in the category tone")
    func bundledCategory() {
        #expect(Self.category(glyph: "house").style == SummaryChip.Style(glyph: "house", tone: .category(Self.color)))
    }

    @Test("A category glyph that is not bundled falls back to the generic tag glyph", arguments: ["rocket", nil])
    func fallback(glyph: String?) {
        #expect(Self.category(glyph: glyph).style == SummaryChip.Style(glyph: "tag", tone: .category(Self.color)))
    }

    @Test(
        "Uncategorized, an account, and a trip use the label tone on the neutral fill",
        arguments: [
            (SummaryChip.Kind.uncategorized, "circle-question-mark"), (.account, "wallet"), (.trip, "luggage"),
        ]
    )
    func labelTone(kind: SummaryChip.Kind, glyph: String) {
        #expect(SummaryChip(kind: kind, name: "Main card").style == SummaryChip.Style(glyph: glyph, tone: .label))
    }
}
