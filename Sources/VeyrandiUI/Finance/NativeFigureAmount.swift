#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeFigureAmount: View {
        let money: Money
        let day: FinancialDate?
        let meaning: NativeFigure.Meaning
        var signed: Bool = false
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            if let time = figures.text(money, on: day, as: meaning) {
                Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
            } else {
                Text(verbatim: Localizer(locale: locale).money(money, signed: signed)).monospacedDigit()
            }
        }
    }
#endif
