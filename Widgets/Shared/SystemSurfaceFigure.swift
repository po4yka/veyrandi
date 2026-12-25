import SwiftUI
import VeyrandiApplication
import VeyrandiCore
#if !VEYRANDI_WIDGET
    import VeyrandiPresentation
    #if os(iOS)
        import VeyrandiUI
    #endif
#endif

struct SystemSurfaceFigure: View {
    let runs: [SystemSurfaceText.Run]
    let isEstimated: Bool
    let size: CGFloat

    init(runs: [SystemSurfaceText.Run], isEstimated: Bool, size: CGFloat) {
        self.runs = runs
        self.isEstimated = isEstimated
        self.size = size
    }

    init(
        _ amount: SystemSurfaceAmount?, currencyCode: String, text: SystemSurfaceText,
        precision: SystemSurfaceText.Precision, size: CGFloat, signed: Bool = false
    ) {
        let currency = amount?.money.currency ?? (Currency(isoCode: currencyCode))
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
        let digits = Self.font(face: "Allo-Bold", size: size)
        let symbol = Self.font(face: "Allo-Medium", size: size * 0.58)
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

    @MainActor
    static func font(face: String, size: CGFloat) -> Font {
        _ = VeyrandiTypography.font(.hero)
        return .custom(face, size: size, relativeTo: .largeTitle)
    }

    @MainActor
    static func text(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        VeyrandiTypography.allo(style, weight: weight)
    }
}

@MainActor
enum SystemSurfaceColor {
    static var negative: Color { named("OverviewNegative") }
    static var positive: Color { named("OverviewPositive") }
    static var warning: Color { named("OverviewWarning") }
    static func tint(_ palette: NativePalette) -> Color { named(SystemSurfacePaletteAsset.tint.name(palette)) }
    static func mark(_ palette: NativePalette) -> Color { named(SystemSurfacePaletteAsset.mark.name(palette)) }
    static func solid(_ palette: NativePalette) -> Color { named(SystemSurfacePaletteAsset.solid.name(palette)) }
    static func chartInk(_ palette: NativePalette) -> Color { named(SystemSurfacePaletteAsset.chartInk.name(palette)) }
    static func chartNeutral(_ palette: NativePalette) -> Color {
        named(SystemSurfacePaletteAsset.chartNeutral.name(palette))
    }
    static func coverDeep(_ palette: NativePalette) -> Color {
        named(SystemSurfacePaletteAsset.coverDeep.name(palette))
    }

    private static func named(_ name: String) -> Color {
        Color(name, bundle: Bundle.presentation)
    }
}

extension EnvironmentValues {
    @Entry var surfacePalette: NativePalette = .slate
}
