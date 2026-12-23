#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeBudgetPaceText {
        static func shown(_ figure: NativeBudgetFigure, locale: Locale) -> String {
            (figure.isEstimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(figure.money)
        }

        static func spoken(_ figure: NativeBudgetFigure, locale: Locale) -> String {
            OverviewPresentation.spoken(figure.money, estimated: figure.isEstimated, locale: locale)
        }

        private static func phrase(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool) -> String {
            guard isSpoken else { return shown(figure, locale: locale) }
            return Localizer(locale: locale).spokenMoney(figure.money, estimated: figure.isEstimated, phrase: true)
        }

        static func left(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let localizer = Localizer(locale: locale)
            return localizer.sentence(localizer("\(phrase(figure, locale: locale, spoken: isSpoken)) left"))
        }

        static func left(
            _ figure: NativeBudgetFigure, until end: FinancialDate, locale: Locale, spoken isSpoken: Bool = false
        ) -> String {
            guard let date = NativeFinancialDay.display(end) else {
                return left(figure, locale: locale, spoken: isSpoken)
            }
            let localizer = Localizer(locale: locale)
            let day = date.formatted(.dateTime.month(isSpoken ? .wide : .abbreviated).day().shown(in: locale))
            return localizer.sentence(
                localizer("\(phrase(figure, locale: locale, spoken: isSpoken)) left until \(day)"))
        }

        static func overBudget(
            _ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false
        ) -> String {
            let localizer = Localizer(locale: locale)
            return localizer.sentence(
                localizer("\(phrase(figure, locale: locale, spoken: isSpoken)) over the budget"))
        }

        static func over(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            Localizer(locale: locale)("Over \(phrase(figure, locale: locale, spoken: isSpoken))")
        }

        static func status(
            _ left: ExactRational?, money: ExactRational?, estimated: Bool, figures: FigureRenderer
        ) -> (shown: String, spoken: String)? {
            guard let left, let time = figures.times([margin(left, money: money, estimated: estimated)])?.first
            else { return nil }
            return status(time, over: left.isNegative, locale: figures.locale)
        }

        static func margin(_ left: ExactRational?, money: ExactRational?, estimated: Bool) -> FigureEntry {
            FigureEntry(hours: left, money: money, as: .cost, estimated: estimated, phrase: true)
        }

        static func status(_ time: FigureTime, over: Bool, locale: Locale) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let spoken = over ? localizer("Over \(time.spoken)") : localizer("\(time.spoken) left")
            let shown = over ? localizer("Over \(time.shown)") : localizer("\(time.shown) left")
            return (shown, localizer.sentence(spoken))
        }

        static func signed(_ figure: NativeBudgetFigure?, over: Bool) -> ExactRational? {
            guard let figure else { return nil }
            return over ? NativeLifeTime.difference(.zero, figure.exact.value) : figure.exact.value
        }

        static func evenPace(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            Localizer(locale: locale)("Even pace: \(phrase(figure, locale: locale, spoken: isSpoken))")
        }

        static func ahead(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            Localizer(locale: locale)("Ahead of even pace by \(phrase(figure, locale: locale, spoken: isSpoken))")
        }

        static func marked(_ pace: NativeBudgetPace) -> [NativeBudgetPace.Day] {
            pace.days.enumerated().filter { index, day in
                !day.spending.value.isZero || index == pace.days.count - 1
            }
            .map(\.element)
        }

        static func summary(_ pace: NativeBudgetPace, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            guard let spent = pace.spent, let limit = pace.limit else { return localizer("Unavailable") }
            let day = pace.days.last?.day ?? pace.period.end
            let date =
                NativeFinancialDay.display(day)?.formatted(.dateTime.day().month(.wide).year().shown(in: locale)) ?? ""
            let amount = phrase(spent, locale: locale, spoken: true)
            let total = phrase(limit, locale: locale, spoken: true)
            let sentence = localizer("Spent \(amount) of the \(total) limit through \(date)")
            guard let overBy = pace.overBy else { return sentence }
            return sentence + ". " + over(overBy, locale: locale, spoken: true)
        }
    }
#endif
