#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBalanceHistoryPlot: Sendable {
        let points: [NativeTrendPoint]
        let includeZero: Bool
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

    enum NativeBalanceHistoryText {
        static func caption(_ history: NativeBalanceHistory, hidden: Bool, locale: Locale) -> String {
            guard let first = history.points.first?.day, let last = history.points.last?.day else { return "" }
            let period = NativeNetWorthHistoryText.period(from: first, to: last, locale: locale)
            guard !hidden, let currency = history.currency else { return period }
            return period + " · " + currency.code
        }
    }
#endif
