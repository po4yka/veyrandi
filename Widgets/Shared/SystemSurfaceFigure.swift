import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

/// A hero figure of a system surface (DESIGN.md sections 2 and 16): Geist Bold digits, the currency at 0.58 of the
/// digit size in the caption color, and "≈" for an estimate. The figure shrinks as one unit, down to 0.7.
struct SystemSurfaceFigure: View {
    let runs: [SystemSurfaceText.Run]
    let isEstimated: Bool
    let size: CGFloat

    init(runs: [SystemSurfaceText.Run], isEstimated: Bool, size: CGFloat) {
        self.runs = runs
        self.isEstimated = isEstimated
        self.size = size
    }

    /// An amount, or the hidden mask in `currencyCode` when the amount is nil.
    init(
        _ amount: SystemSurfaceAmount?, currencyCode: String, text: SystemSurfaceText,
        precision: SystemSurfaceText.Precision, size: CGFloat, signed: Bool = false
    ) {
        let currency = amount?.money.currency ?? (try? Currency(code: currencyCode))
        self.runs =
            currency.map { text.runs(amount?.money, currency: $0, precision: precision, signed: signed) }
            ?? [SystemSurfaceText.Run(text: "••••", isSymbol: false)]
        self.isEstimated = amount?.isEstimated ?? false
        self.size = size
    }

    var body: some View {
        Text(attributed)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .monospacedDigit()
    }

    private var attributed: AttributedString {
        let digits = Self.font(face: "Geist-Bold", size: size)
        let symbol = Self.font(face: "Geist-Medium", size: size * 0.58)
        var result = AttributedString()
        if isEstimated { result += Self.piece("≈\u{00A0}", font: symbol, color: .secondary) }
        for run in runs {
            result += Self.piece(run.text, font: run.isSymbol ? symbol : digits, color: run.isSymbol ? .secondary : nil)
        }
        return result
    }

    private static func piece(_ text: String, font: Font, color: Color?) -> AttributedString {
        var piece = AttributedString(text)
        piece.font = font
        if let color { piece.foregroundColor = color }
        return piece
    }

    /// A bundled Geist face. Reading a product font first registers the bundled faces in this process; a face that
    /// is not available falls back to the system font.
    @MainActor
    static func font(face: String, size: CGFloat) -> Font {
        _ = VeyrandiTypography.font(.hero)
        return .custom(face, size: size, relativeTo: .largeTitle)
    }
}

/// Colors of the product palette that system surfaces use, read from the `VeyrandiUI` asset catalog.
@MainActor
enum SystemSurfaceColor {
    static var negative: Color { named("OverviewNegative") }
    static var positive: Color { named("OverviewPositive") }
    static var warning: Color { named("OverviewWarning") }
    static func tint(_ palette: NativePalette) -> Color { named(SystemSurfacePaletteAsset.tint.name(palette)) }
    static func chartInk(_ palette: NativePalette) -> Color { named(SystemSurfacePaletteAsset.chartInk.name(palette)) }
    static func chartNeutral(_ palette: NativePalette) -> Color {
        named(SystemSurfacePaletteAsset.chartNeutral.name(palette))
    }
    static func coverDeep(_ palette: NativePalette) -> Color {
        named(SystemSurfacePaletteAsset.coverDeep.name(palette))
    }

    private static func named(_ name: String) -> Color {
        Color(name, bundle: VeyrandiTypography.localizationBundle)
    }
}

extension EnvironmentValues {
    /// The palette of the snapshot or the Live Activity that the surface draws.
    @Entry var surfacePalette: NativePalette = .slate
}
