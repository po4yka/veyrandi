#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBalanceHistoryPlot: Sendable {
        let points: [NativeTrendPoint]
        let includeZero: Bool
        let axisTicks: [Double]
        let currency: Currency?
        var timeAxis: NativeChartTimeAxis?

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

        static func time(_ history: NativeBalanceHistory, figures: FigureRenderer) -> NativeBalanceHistoryPlot? {
            guard figures.basis != nil else { return nil }
            var hours: [Double] = []
            var spoken: [String] = []
            for point in history.points {
                guard let value = figures.hours(point.balance, on: point.day),
                    let text = figures.text(point.balance, on: point.day, as: .level)
                else { return nil }
                hours.append(value)
                spoken.append(text.spoken)
            }
            let axis = NativeChartTimeAxis(largest: hours)
            let points = history.points.indices.map { index in
                NativeTrendPoint(
                    day: history.points[index].day, value: axis.plotted(hours[index]),
                    isCurrent: history.points[index].isCurrent, spoken: spoken[index])
            }
            let includeZero = history.hasNegativeBalance
            return NativeBalanceHistoryPlot(
                points: points, includeZero: includeZero,
                axisTicks: NativeChartGeometry.axis(values: points.compactMap(\.value), includeZero: includeZero).ticks,
                currency: nil, timeAxis: axis)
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
