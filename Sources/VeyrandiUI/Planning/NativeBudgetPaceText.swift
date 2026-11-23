#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The words of the budget pace chart and the budget bar. Every amount comes from the amount formatter of the
    /// exact value (`Localizer.money`, `OverviewPresentation.spoken`); the plotted `Double` never reaches a text.
    enum NativeBudgetPaceText {
        /// The shown amount, with the ≈ sign when quantization rounded it.
        static func shown(_ figure: NativeBudgetFigure, locale: Locale) -> String {
            (figure.isEstimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(figure.money)
        }

        static func spoken(_ figure: NativeBudgetFigure, locale: Locale) -> String {
            OverviewPresentation.spoken(figure.money, estimated: figure.isEstimated, locale: locale)
        }

        /// The status of a budget that is not over, for example "EUR 6.90 left".
        static func left(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("\(amount) left")
        }

        /// The status of an over budget, for example "Over EUR 48.40". The view adds the negative symbol.
        static func over(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("Over \(amount)")
        }

        /// The even-pace amount at today, for example "Even pace: EUR 200.00". The main budget block states it once.
        static func evenPace(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("Even pace: \(amount)")
        }

        /// The spending above the even pace at today, for example "Ahead of even pace by EUR 60.00". The view adds
        /// the warning symbol.
        static func ahead(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("Ahead of even pace by \(amount)")
        }

        /// The days on which the line changes, and the last day: the marks that VoiceOver and the audio graph
        /// read. A day that holds the value of the day before adds nothing to say.
        static func marked(_ pace: NativeBudgetPace) -> [NativeBudgetPace.Day] {
            pace.days.enumerated().filter { index, day in
                !day.spending.value.isZero || index == pace.days.count - 1
            }
            .map(\.element)
        }

        /// One sentence that states the spending, the limit, and the day it is read at; an over budget adds how much.
        static func summary(_ pace: NativeBudgetPace, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            guard let spent = pace.spent, let limit = pace.limit else { return localizer("Unavailable") }
            let day = pace.days.last?.day ?? pace.period.end
            let date =
                NativeFinancialDay.display(day)?.formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
            let sentence = localizer(
                "Spent \(spoken(spent, locale: locale)) of the \(spoken(limit, locale: locale)) limit through \(date)")
            guard let overBy = pace.overBy else { return sentence }
            return sentence + ". " + over(overBy, locale: locale, spoken: true)
        }
    }
#endif
