#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication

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

        private var axisLabels: NativeAmountAxisLabels? {
            plot.currency.map {
                NativeAmountAxisLabels(ticks: plot.axisTicks, currency: $0, locale: locale, notation: .wholeUnits)
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: NativeBalanceHistoryText.caption(history, hidden: hidden, locale: locale))
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                NativeTrendLineChart(
                    points: plot.points, title: Localizer(locale: locale)("Balance history"),
                    axisDays: [history.points.first?.day, history.points.last?.day].compactMap { $0 },
                    axisText: axisLabels.map { labels in { labels($0) } }, includeZero: plot.includeZero
                )
                .frame(height: max(100, plotHeight))
                .accessibilityIdentifier("native.chart.balanceHistory.plot")
            }
        }
    }

    struct NativeBalanceHistoryRow: View {
        let title: LocalizedStringKey
        let row: NativeBalanceHistory.Row
        let identifier: String
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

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
                        .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
                if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                OverviewAmount(money: row.balance)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(identifier)
        }
    }
#endif
