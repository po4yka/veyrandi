import CoreText
import SwiftUI
import Testing
@testable import VeyrandiUI

private typealias Spec = VeyrandiTypography.Specification

@Test(
    "Each style keeps its text style, weight, face, size, and tracking",
    arguments: [
        (VeyrandiTypography.Style.title, Spec(face: nil, textStyle: .title2, weight: .bold)),
        (.headline, Spec(face: nil, textStyle: .headline, weight: .semibold)),
        (.body, Spec(face: nil, textStyle: .body, weight: .regular)),
        (.callout, Spec(face: nil, textStyle: .callout, weight: .medium)),
        (.caption, Spec(face: nil, textStyle: .caption, weight: .regular)),
        (.cardCaption, Spec(face: nil, textStyle: .subheadline, weight: .regular)),
        (.stateWordLead, Spec(face: nil, textStyle: .title, weight: .semibold)),
        (.stateWord, Spec(face: nil, textStyle: .title2, weight: .semibold)),
        (.heroLead, Spec(face: "Geist-Bold", size: 48, tracking: -0.03, textStyle: .largeTitle, weight: .bold)),
        (.hero, Spec(face: "Geist-Bold", size: 34, tracking: -0.02, textStyle: .largeTitle, weight: .bold)),
        (.heroLeadSymbol, Spec(face: "Geist-Medium", size: 28, textStyle: .largeTitle, weight: .medium)),
        (.heroSymbol, Spec(face: "Geist-Medium", size: 20, textStyle: .largeTitle, weight: .medium)),
        (.summary, Spec(face: "Geist-SemiBold", size: 22, tracking: -0.012, textStyle: .title2, weight: .semibold)),
        (.summaryCard, Spec(face: "Geist-SemiBold", size: 20, tracking: -0.012, textStyle: .title3, weight: .semibold)),
        (.summaryChip, Spec(face: "Geist-Medium", size: 19, textStyle: .title2, weight: .medium)),
        (.summaryCardChip, Spec(face: "Geist-Medium", size: 17, textStyle: .title3, weight: .medium)),
    ]
)
func styleSpecification(style: VeyrandiTypography.Style, expected: VeyrandiTypography.Specification) {
    #expect(VeyrandiTypography.specification(of: style) == expected)
}

@Test("Tracking in points is the em value times the size and grows with Dynamic Type")
@MainActor
func trackingScalesWithTheFont() {
    #expect(abs(VeyrandiTypography.tracking(.heroLead, scale: 1) - -1.44) < 0.0001)
    #expect(abs(VeyrandiTypography.tracking(.heroLead, scale: 1.5) - -2.16) < 0.0001)
    #expect(abs(VeyrandiTypography.tracking(.hero, scale: 1) - -0.68) < 0.0001)
    #expect(abs(VeyrandiTypography.tracking(.summary, scale: 1) - -0.264) < 0.0001)
    for style in [VeyrandiTypography.Style.heroLeadSymbol, .summaryChip, .body] {
        #expect(VeyrandiTypography.tracking(style, scale: 2) == 0)
    }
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

@Suite("Font registration") @MainActor struct FontRegistrationTests {
    @Test("A face that is already registered does not stop the others")
    func registrationSurvivesAnAlreadyRegisteredFace() throws {
        let bundle = try #require(VeyrandiTypography.resourceBundle())
        let names = VeyrandiTypography.faceNames
        #expect(VeyrandiTypography.register(names: ["Geist-Regular"], in: bundle) == ["Geist-Regular"])
        #expect(VeyrandiTypography.register(names: names, in: bundle) == Set(names))
        #expect(VeyrandiTypography.register(names: names, in: bundle) == Set(names))
    }

    @Test("A face that is missing from the bundle is left out and the rest still register")
    func aMissingFaceIsLeftOut() throws {
        let bundle = try #require(VeyrandiTypography.resourceBundle())
        let result = VeyrandiTypography.register(names: ["Geist-Missing", "Geist-Bold"], in: bundle)
        #expect(result == ["Geist-Bold"])
    }

    @Test("No bundle gives no faces")
    func noBundleGivesNoFaces() {
        #expect(VeyrandiTypography.register(names: VeyrandiTypography.faceNames, in: nil).isEmpty)
    }

    @Test("An absent resource bundle is nil and does not trap")
    func anAbsentResourceBundleIsNil() {
        #expect(VeyrandiTypography.resourceBundle(named: "VeyrandiUI_DoesNotExist") == nil)
    }
}

@Test("Localization uses the resource bundle, and the main bundle when the resources are absent")
@MainActor
func localizationBundleFallsBackToTheMainBundle() throws {
    let resources = try #require(VeyrandiTypography.resourceBundle())
    #expect(VeyrandiTypography.localizationBundle(resources) == resources)
    #expect(VeyrandiTypography.localizationBundle(nil) == Bundle.main)
}
