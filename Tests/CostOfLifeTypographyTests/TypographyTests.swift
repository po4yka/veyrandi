import CoreText
import CostOfLifeUI
import Testing

@Test("Home content registers each bundled Geist face")
@MainActor
func homeRegistersGeist() {
    _ = HomeView().body
    _ = HomeView().body

    for name in ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold"] {
        let font = CTFontCreateWithName(name as CFString, 17, nil)
        #expect(CTFontCopyPostScriptName(font) as String == name)
        let characters = Array("Расходы Доходы".utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        #expect(CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count))
        #expect(glyphs.allSatisfy { $0 != 0 })
    }
}
