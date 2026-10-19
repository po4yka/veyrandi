#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The readout above the net worth plot (DESIGN.md section 5, Health-style header). At rest it shows the
    /// dates of the range and the change over the range, signed and unavailable across a gap. With a selection it
    /// shows the date of the snapshot, its value, and its change since the previous snapshot. It updates at once,
    /// and VoiceOver reads it before the plot. Hidden amounts hide every value and the change line.
    struct NativeNetWorthHistoryReadout: View {
        let history: NativeNetWorthHistory
        let range: NativeNetWorthHistory.Range
        let selected: NativeNetWorthHistory.Row?
        let currency: Currency
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Group {
                if let selected {
                    selectedReadout(selected)
                } else {
                    restReadout
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.chart.netWorthHistory.readout")
        }

        private var restReadout: some View {
            let summary = history.summary(in: range)
            let dates = summary.map { NativeNetWorthHistoryText.period(from: $0.first, to: $0.last, locale: locale) }
            return NativeChartReadout(
                label: Text.shell("Change"), money: summary?.change, estimated: summary?.isEstimated ?? false,
                signed: true, caption: [dates, currency.code].compactMap { $0 }.joined(separator: " · "))
        }

        private func selectedReadout(_ row: NativeNetWorthHistory.Row) -> some View {
            NativeChartReadout(
                label: Text(verbatim: NativeNetWorthHistoryText.date(row.date, locale: locale)), money: row.netWorth,
                estimated: row.isEstimated,
                caption: NativeNetWorthHistoryText.status(isCurrent: row.isCurrent, locale: locale) + " · "
                    + currency.code
            ) {
                changeLine(row)
            }
        }

        /// The change since the previous snapshot. The first snapshot has no earlier date to name, and a gap
        /// leaves the change unavailable.
        @ViewBuilder private func changeLine(_ row: NativeNetWorthHistory.Row) -> some View {
            if !hidden {
                let localizer = Localizer(locale: locale)
                let previous = history.rows.last { $0.date < row.date }
                let label =
                    previous.map {
                        localizer("Change since \(NativeNetWorthHistoryText.date($0.date, locale: locale))")
                    } ?? localizer("Change")
                let layout =
                    textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
                layout {
                    Text(verbatim: label).font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    OverviewAmount(money: row.change, signed: true, estimated: row.isEstimated)
                }
            }
        }
    }
#endif
