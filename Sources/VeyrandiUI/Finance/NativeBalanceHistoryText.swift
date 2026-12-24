#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBalanceHistoryPlot: Equatable, Sendable {
        let history: NativeBalanceHistory
        let points: [NativeTrendPoint]
        let level: NativeBalanceLevel
        let showsTime: Bool

        init?(_ history: NativeBalanceHistory, figures: FigureRenderer) {
            guard let opening = history.opening else { return nil }
            let time = figures.plot(
                [FigureEntry(opening.balance, on: opening.day, as: .level, estimated: false)]
                    + history.points.map { FigureEntry($0.balance, on: $0.day, as: .level, estimated: false) })
            var spokenByBalance: [Money: String] = [:]
            let points = history.points.enumerated().map { index, point in
                if let time = time?[index + 1] {
                    return NativeTrendPoint(
                        day: point.day, value: time.hours, isCurrent: point.isCurrent, spoken: time.time.spoken)
                }
                let spoken =
                    spokenByBalance[point.balance]
                    ?? OverviewPresentation.spoken(point.balance, estimated: false, locale: figures.locale)
                spokenByBalance[point.balance] = spoken
                return NativeTrendPoint(
                    day: point.day, value: point.plotted, isCurrent: point.isCurrent, spoken: spoken)
            }
            guard
                let level = NativeBalanceLevel(
                    opening: time?[0].hours ?? NativeChartValue.plotted(opening.balance),
                    closings: points.compactMap(\.value),
                    firstCurrentDay: points.firstIndex(where: \.isCurrent) ?? points.count)
            else { return nil }
            self.history = history
            self.points = points
            self.level = level
            showsTime = time != nil
        }
    }

    enum NativeBalanceHistoryText {
        static func caption(_ history: NativeBalanceHistory, showsTime: Bool, locale: Locale) -> String {
            guard let first = history.points.first?.day, let last = history.points.last?.day else { return "" }
            let period = NativeNetWorthHistoryText.period(from: first, to: last, locale: locale)
            guard !showsTime, let currency = history.currency else { return period }
            return period + " · " + currency.code
        }
    }
#endif
