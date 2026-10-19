#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication

    /// The result of the load of a balance history, for the account detail: the projection with the plot built
    /// from it, or Unavailable when the unit cannot be read. Both are built off the main actor.
    enum NativeBalanceHistoryLoad {
        case loaded(NativeBalanceHistory, NativeBalanceHistoryPlot)
        case unavailable
    }

    /// The Balance history section of the account detail (DESIGN.md section 5, trend-line rule; the account
    /// page of Records and entry): the balance of the unit on each day from its opening date to today as a trend
    /// line in the currency of the unit, and the rows Opening balance, Lowest balance, and Latest balance with
    /// their dates and exact amounts as the list equivalent. With fewer than two days it says that there is no
    /// history yet and draws no chart. Hidden amounts keep the gridlines and the dates and hide the line and the
    /// amounts of the rows. The caller shows the section only after a load result and only in a wide window.
    struct NativeBalanceHistorySection: View {
        /// The window width from which the account page shows the history (DESIGN.md section 11, owner decision of
        /// 15 October 2026: about 1100 pt and wider). The window, not the page: a visible sidebar narrows the page.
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

    /// The caption and the plot of the balance history. The caption names the period and the currency and is
    /// read before the plot; the plot is the shared trend line with the first and the last date on the axis and
    /// whole-unit gridlines. The domain includes zero only when a balance is negative. The plot keeps at least
    /// 100 pt of height, and the axis labels hide at an accessibility text size before the plot shrinks.
    struct NativeBalanceHistoryChart: View {
        let history: NativeBalanceHistory
        let plot: NativeBalanceHistoryPlot
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 150

        /// Whole-unit gridline labels in the currency of the unit, from the exact ticks of the plot.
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

    /// One row of the balance history: the title and its date on one side and the exact amount on the other, one
    /// under the other at an accessibility text size. The amount is hidden with hidden amounts.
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
