import CoreText
import Testing
import UIKit
import VeyrandiApplication
import VeyrandiCore

@MainActor
struct WidgetResourceTests {
    private final class BundleToken {}

    @Test func widgetRegistersItsOwnGeistFaces() throws {
        let bundle = Bundle(for: BundleToken.self)
        #expect(VeyrandiTypography.localizationBundle == bundle)
        _ = SystemSurfaceFigure.font(face: "Geist-Bold", size: 34)
        for name in ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold"] {
            #expect(bundle.url(forResource: name, withExtension: "ttf") != nil)
            #expect(VeyrandiTypography.availableFaces.contains(name))
            let font = CTFontCreateWithName(name as CFString, 17, nil)
            #expect(CTFontCopyPostScriptName(font) as String == name)
        }
    }

    @Test func widgetResolvesEachPaletteAndStatusColor() {
        let bundle = VeyrandiTypography.localizationBundle
        let names = SystemSurfacePaletteAsset.allCases.flatMap { asset in
            NativePalette.allCases.map { asset.name($0) }
        }
        for name in names + ["OverviewNegative", "OverviewPositive", "OverviewWarning"] {
            #expect(UIColor(named: name, in: bundle, compatibleWith: nil) != nil, "\(name)")
        }
    }

    @Test func widgetResolvesCategoryAndFallbackSymbols() {
        let bundle = VeyrandiTypography.localizationBundle
        for name in CategoryIcon.allCases.map(\.rawValue) + ["circle-dashed", "tag"] {
            #expect(UIImage(named: name, in: bundle, with: nil)?.isSymbolImage == true, "\(name)")
        }
    }
}
