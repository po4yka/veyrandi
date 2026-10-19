#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// What the plot of a balance history draws: the trend points with their spoken text, whether the domain
    /// includes zero, and the gridlines of the axis with the currency of their labels. It is built once for a
    /// history and a locale in the load task of the account detail, off the main actor, so the view body only
    /// hands it to the chart. The spoken text comes from the amount formatter of the exact `Money` and is built
    /// once for each distinct balance, because a balance repeats on every day without a movement. Hidden amounts
    /// need no separate build: the trend line draws and speaks nothing while amounts are hidden.
    struct NativeBalanceHistoryPlot: Sendable {
        let points: [NativeTrendPoint]
        let includeZero: Bool
        /// The gridlines that the chart draws for these points; the labels come from the exact ticks.
        let axisTicks: [Double]
        let currency: Currency?

        static func make(_ history: NativeBalanceHistory, locale: Locale) -> NativeBalanceHistoryPlot {
            var spokenByBalance: [Money: String] = [:]
            let points = history.points.map { point in
                let spoken =
                    spokenByBalance[point.balance]
                    ?? OverviewPresentation.spoken(point.balance, estimated: false, locale: locale)
                spokenByBalance[point.balance] = spoken
                return NativeTrendPoint(
                    day: point.day, value: point.plotted, isCurrent: point.isCurrent, spoken: spoken)
            }
            let includeZero = history.hasNegativeBalance
            return NativeBalanceHistoryPlot(
                points: points, includeZero: includeZero,
                axisTicks: NativeChartGeometry.axis(values: points.compactMap(\.value), includeZero: includeZero).ticks,
                currency: history.currency)
        }
    }

    /// The words of the balance history. Every amount comes from the amount formatter of the exact `Money`
    /// (`Localizer`, `OverviewPresentation`); the plotted `Double` never reaches a text, except the whole-unit
    /// scale value of an axis gridline (`NativeAmountAxisLabels`).
    enum NativeBalanceHistoryText {
        /// The period of the history, and the currency of the unit unless amounts are hidden. It is the text
        /// summary that VoiceOver reads before the plot.
        static func caption(_ history: NativeBalanceHistory, hidden: Bool, locale: Locale) -> String {
            guard let first = history.points.first?.day, let last = history.points.last?.day else { return "" }
            let period = NativeNetWorthHistoryText.period(from: first, to: last, locale: locale)
            guard !hidden, let currency = history.currency else { return period }
            return period + " · " + currency.code
        }
    }
#endif
