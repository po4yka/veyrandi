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

        static func left(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("\(amount) left")
        }

        static func over(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("Over \(amount)")
        }

        static func status(
            _ left: ExactRational?, estimated: Bool, figures: FigureRenderer
        ) -> (shown: String, spoken: String)? {
            guard let left else { return nil }
            let magnitude = left.isNegative ? NativeLifeTime.difference(.zero, left) : left
            let localizer = Localizer(locale: figures.locale)
            guard let figure = figures.text(NativeFigure(.hours(magnitude), as: .level)) else { return nil }
            let text = localizer.estimate(figure, if: estimated, within: left.isNegative)
            return left.isNegative
                ? (localizer("Over \(text.shown)"), localizer("Over \(text.spoken)"))
                : (localizer("\(text.shown) left"), localizer("\(text.spoken) left"))
        }

        static func evenPace(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("Even pace: \(amount)")
        }

        static func ahead(_ figure: NativeBudgetFigure, locale: Locale, spoken isSpoken: Bool = false) -> String {
            let amount = isSpoken ? spoken(figure, locale: locale) : shown(figure, locale: locale)
            return Localizer(locale: locale)("Ahead of even pace by \(amount)")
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
                NativeFinancialDay.display(day)?.formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
            let sentence = localizer(
                "Spent \(spoken(spent, locale: locale)) of the \(spoken(limit, locale: locale)) limit through \(date)")
            guard let overBy = pace.overBy else { return sentence }
            return sentence + ". " + over(overBy, locale: locale, spoken: true)
        }
    }
#endif
