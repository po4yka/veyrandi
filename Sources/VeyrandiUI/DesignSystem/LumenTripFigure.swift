#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// An exact amount in the Lumen card figure style on a cover color: the whole part in the cover ink, the
    /// minor units and the symbol at 0.58 of the size in the secondary cover ink, tabular digits, one line. A
    /// changed value rolls its digits; Reduce Motion changes it with a fade. The parent gives the spoken form.
    struct LumenTripFigure: View {
        let money: Money
        var estimated = false
        let ink: Color
        let minorInk: Color
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            // The Double is an animation hint only; the text stays exact.
            let hint = (money.amount.decimalValue as NSDecimalNumber).doubleValue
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
