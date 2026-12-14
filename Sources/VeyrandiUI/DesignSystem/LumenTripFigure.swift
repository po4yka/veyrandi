#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct LumenTripFigure: View {
        let money: Money
        var estimated = false
        let ink: Color
        let minorInk: Color
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let hint = NativeChartValue.plotted(money)
            Text(styled)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(reduceMotion || hidden ? .opacity : .numericText(value: hint))
                .animation(reduceMotion ? Motion.fade : Motion.settle(), value: hint)
        }

        private var styled: AttributedString {
            let whole = Lumen.figureFont(28, weight: .semibold, relativeTo: .title2)
            let minor = Lumen.figureFont((28 * Lumen.minorScale).rounded(), weight: .medium, relativeTo: .title2)
            var styled = AttributedString()
            if estimated && !hidden {
                var mark = AttributedString("≈\u{00A0}")
                mark.font = minor
                mark.foregroundColor = minorInk
                styled += mark
            }
            var runs = LumenFigureParts.parts(
                money, currency: money.currency, hidden: hidden, signed: false, locale: locale)
            for (role, range) in runs.runs[LumenFigureRoleAttribute.self] {
                runs[range].font = role == .whole ? whole : minor
                runs[range].foregroundColor = role == .whole ? ink : minorInk
            }
            styled += runs
            return styled
        }
    }
#endif
