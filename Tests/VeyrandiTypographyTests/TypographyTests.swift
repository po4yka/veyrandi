import CoreText
import SwiftUI
import Testing
@testable import VeyrandiUI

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

private func localizedBundle(_ language: String, in resources: Bundle) throws -> Bundle {
    let table = try #require(
        resources.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language))
    return try #require(Bundle(url: table.deletingLastPathComponent()))
}

@Test(
    "The home strings have English and Russian entries in the module catalog",
    arguments: ["en", "ru"],
    ["Ready to build", "The app is ready for its first feature."]
)
@MainActor
func homeStringsAreLocalized(language: String, key: String) throws {
    let resources = try #require(VeyrandiTypography.resourceBundle())
    let localized = try localizedBundle(language, in: resources)
    let missing = "\u{0}missing"
    #expect(localized.localizedString(forKey: key, value: missing, table: nil) != missing)
}

@Test("The Russian home strings differ from the English keys")
@MainActor
func russianHomeStringsAreTranslated() throws {
    let resources = try #require(VeyrandiTypography.resourceBundle())
    let russian = try localizedBundle("ru", in: resources)
    for key in ["Ready to build", "The app is ready for its first feature."] {
        #expect(russian.localizedString(forKey: key, value: nil, table: nil) != key)
    }
}

@Test("Localization uses the resource bundle, and the main bundle when the resources are absent")
@MainActor
func localizationBundleFallsBackToTheMainBundle() throws {
    let resources = try #require(VeyrandiTypography.resourceBundle())
    #expect(VeyrandiTypography.localizationBundle(resources) == resources)
    #expect(VeyrandiTypography.localizationBundle(nil) == Bundle.main)
}
