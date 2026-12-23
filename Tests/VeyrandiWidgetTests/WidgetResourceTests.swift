import CoreText
import Testing
import UIKit
import VeyrandiApplication
import VeyrandiCore

@MainActor
struct WidgetResourceTests {
    private final class BundleToken {}

    @Test func widgetRegistersItsOwnAlloFaces() throws {
        let bundle = Bundle(for: BundleToken.self)
        #expect(Bundle.presentation == bundle)
        _ = SystemSurfaceFigure.font(face: "Allo-Bold", size: 34)
        for name in ["Allo-Regular", "Allo-Medium", "Allo-SemiBold", "Allo-Bold"] {
            #expect(bundle.url(forResource: name, withExtension: "otf") != nil)
            #expect(VeyrandiTypography.availableFaces.contains(name))
            let font = CTFontCreateWithName(name as CFString, 17, nil)
            #expect(CTFontCopyPostScriptName(font) as String == name)
        }
    }

    @Test func widgetResolvesEachPaletteAndStatusColor() {
        let bundle = Bundle.presentation
        let names = SystemSurfacePaletteAsset.allCases.flatMap { asset in
            NativePalette.allCases.map { asset.name($0) }
        }
        for name in names + ["OverviewNegative", "OverviewPositive", "OverviewWarning"] {
            #expect(UIColor(named: name, in: bundle, compatibleWith: nil) != nil, "\(name)")
        }
    }

    @Test func widgetResolvesCategoryAndFallbackSymbols() {
        let bundle = Bundle.presentation
        let others = ["circle-question-mark", "tag", "tab-capital", "tab-planning"]
        for name in CategoryIcon.allCases.map(\.rawValue) + others {
            #expect(UIImage(named: name, in: bundle, with: nil)?.isSymbolImage == true, "\(name)")
        }
    }
}
