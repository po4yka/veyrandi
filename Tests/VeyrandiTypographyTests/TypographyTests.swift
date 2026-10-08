import CoreText
import SwiftUI
import Testing
import VeyrandiUI

private typealias Spec = VeyrandiTypography.Specification

@Test(
    "Each style keeps its text style, weight, face, and size",
    arguments: [
        (VeyrandiTypography.Style.title, Spec(face: nil, textStyle: .title2, weight: .bold)),
        (.headline, Spec(face: nil, textStyle: .headline, weight: .semibold)),
        (.body, Spec(face: nil, textStyle: .body, weight: .regular)),
        (.callout, Spec(face: nil, textStyle: .callout, weight: .medium)),
        (.caption, Spec(face: nil, textStyle: .caption, weight: .regular)),
        (.cardCaption, Spec(face: nil, textStyle: .subheadline, weight: .regular)),
        (.stateWordLead, Spec(face: nil, textStyle: .title, weight: .semibold)),
        (.stateWord, Spec(face: nil, textStyle: .title2, weight: .semibold)),
        (.heroLead, Spec(face: "Geist-Bold", size: 48, textStyle: .largeTitle, weight: .bold)),
        (.hero, Spec(face: "Geist-Bold", size: 34, textStyle: .largeTitle, weight: .bold)),
        (.heroLeadSymbol, Spec(face: "Geist-Medium", size: 28, textStyle: .largeTitle, weight: .medium)),
        (.heroSymbol, Spec(face: "Geist-Medium", size: 20, textStyle: .largeTitle, weight: .medium)),
        (.summary, Spec(face: "Geist-SemiBold", size: 22, textStyle: .title2, weight: .semibold)),
        (.summaryCard, Spec(face: "Geist-SemiBold", size: 20, textStyle: .title3, weight: .semibold)),
        (.summaryChip, Spec(face: "Geist-Medium", size: 19, textStyle: .title2, weight: .medium)),
        (.summaryCardChip, Spec(face: "Geist-Medium", size: 17, textStyle: .title3, weight: .medium)),
    ]
)
func styleSpecification(style: VeyrandiTypography.Style, expected: VeyrandiTypography.Specification) {
    #expect(VeyrandiTypography.specification(of: style) == expected)
}

@Test("Display text registers each bundled Geist face")
@MainActor
func displayTextRegistersGeist() {
    _ = VeyrandiTypography.font(.hero)
    _ = VeyrandiTypography.font(.summary)

    for name in ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold"] {
        let font = CTFontCreateWithName(name as CFString, 17, nil)
        #expect(CTFontCopyPostScriptName(font) as String == name)
        let characters = Array("Расходы Доходы".utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        #expect(CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count))
        #expect(glyphs.allSatisfy { $0 != 0 })
    }
}
