import CoreText
import SwiftUI
import Testing
import VeyrandiUI

private typealias Spec = VeyrandiTypography.Specification

@Test(
    "Each style keeps its text style, weight, and face",
    arguments: [
        (VeyrandiTypography.Style.title, Spec(face: nil, textStyle: .title2, weight: .bold)),
        (.headline, Spec(face: nil, textStyle: .headline, weight: .semibold)),
        (.body, Spec(face: nil, textStyle: .body, weight: .regular)),
        (.callout, Spec(face: nil, textStyle: .callout, weight: .medium)),
        (.caption, Spec(face: nil, textStyle: .caption, weight: .regular)),
        (.hero, Spec(face: "Geist-Bold", textStyle: .largeTitle, weight: .bold)),
        (.summary, Spec(face: "Geist-SemiBold", textStyle: .title2, weight: .semibold)),
        (.summaryChip, Spec(face: "Geist-Medium", textStyle: .body, weight: .medium)),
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
