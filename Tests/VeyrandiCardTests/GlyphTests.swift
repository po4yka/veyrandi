#if canImport(UIKit)
    import Testing
    import UIKit
    import VeyrandiUI

    /// Runs in the iOS unit lane; the app loads the glyphs on iOS.
    @Test("Every chip glyph loads from VeyrandiUI as a symbol image", arguments: SummaryChip.bundledGlyphs.sorted())
    func glyphIsSymbol(name: String) {
        #expect(UIImage(named: name, in: SummaryChip.glyphBundle, with: nil)?.isSymbolImage == true)
    }
#endif
