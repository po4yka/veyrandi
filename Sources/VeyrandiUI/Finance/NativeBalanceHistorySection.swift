#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    enum NativeBalanceHistoryLoad {
        case loaded(NativeBalanceHistory, NativeBalanceHistoryPlot)
        case unavailable
    }

    struct NativeBalanceHistorySection: View {
        nonisolated static let minimumWindowWidth: CGFloat = 1100

        let load: NativeBalanceHistoryLoad

        var body: some View {
            Section {
                switch load {
                case .unavailable:
                    Text.shell("Unavailable").foregroundStyle(OverviewColors.secondaryLabel)
                        .accessibilityIdentifier("native.chart.balanceHistory.unavailable")
                case .loaded(let history, let plot):
                    if history.state == .history {
                        NativeBalanceHistoryChart(history: history, plot: plot)
                        rows(history)
                    } else {
                        Text.shell("No balance history yet").foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityIdentifier("native.chart.balanceHistory.empty")
                    }
                }
            } header: {
                Text.shell("Balance history").foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        @ViewBuilder private func rows(_ history: NativeBalanceHistory) -> some View {
            if let opening = history.opening {
                NativeBalanceHistoryRow(
                    title: "Opening balance", row: opening, identifier: "native.chart.balanceHistory.opening")
            }
            if let lowest = history.lowest {
                NativeBalanceHistoryRow(
                    title: "Lowest balance", row: lowest, identifier: "native.chart.balanceHistory.lowest")
            }
            if let latest = history.latest {
                NativeBalanceHistoryRow(
                    title: "Latest balance", row: latest, identifier: "native.chart.balanceHistory.latest")
            }
        }
    }

    struct NativeBalanceHistoryChart: View {
        let history: NativeBalanceHistory
        let plot: NativeBalanceHistoryPlot
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 150
        @Figures private var figures
        @State private var timePlot: NativeBalanceHistoryPlot?

        private var shown: NativeBalanceHistoryPlot { timePlot ?? plot }

        private var axisText: ((Double) -> String)? {
            if let axis = shown.timeAxis { return { [locale] in axis.label($0, locale: locale) } }
            return plot.currency.map {
                let labels = NativeAmountAxisLabels(
                    ticks: plot.axisTicks, currency: $0, locale: locale, notation: .wholeUnits)
                return { labels($0) }
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(
                    verbatim: NativeBalanceHistoryText.caption(
                        history, hidden: hidden || timePlot != nil, locale: locale)
                )
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                NativeTrendLineChart(
                    points: shown.points, title: Localizer(locale: locale)("Balance history"),
                    axisDays: [history.points.first?.day, history.points.last?.day].compactMap { $0 },
                    axisText: axisText, includeZero: shown.includeZero
                )
                .frame(height: max(100, plotHeight))
                .accessibilityIdentifier("native.chart.balanceHistory.plot")
            }
            .task(id: TimeInput(history: history, figures: figures)) {
                timePlot = NativeBalanceHistoryPlot.time(history, figures: figures)
            }
        }

        private struct TimeInput: Hashable {
            let history: NativeBalanceHistory
            let figures: FigureRenderer
        }
    }

    struct NativeBalanceHistoryRow: View {
        let title: LocalizedStringKey
        let row: NativeBalanceHistory.Row
        let identifier: String
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        private var layout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        }

        var body: some View {
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell(title)
                    Text(verbatim: NativeNetWorthHistoryText.date(row.day, locale: locale))
                        .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                }
                if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                OverviewAmount(
                    money: row.balance, time: figures.text(row.balance, on: row.day, as: .level, estimated: false))
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(identifier)
        }
    }
#endif
