#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeFigureAmount: View {
        let money: Money
        let day: FinancialDate?
        let meaning: NativeFigure.Meaning
        var signed: Bool = false
        var parts: Result<[NativeLifeTimePart], any Error>?
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var time: (shown: String, spoken: String)? {
            guard let parts else { return figures.text(money, on: day, as: meaning, estimated: false) }
            let figure = NativeFigure(.parts(parts), as: meaning)
            return figures.text(FigureEntry(figure, money: ExactRational(money.amount), estimated: false))
        }

        var body: some View {
            Group {
                if let time {
                    Text(verbatim: time.shown).accessibilityLabel(Text(verbatim: time.spoken))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(money, signed: signed))
                }
            }
            .monospacedDigit()
            .fittedFigure()
        }
    }
#endif
