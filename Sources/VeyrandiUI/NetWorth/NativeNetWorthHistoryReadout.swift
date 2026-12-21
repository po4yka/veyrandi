#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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

        @ViewBuilder private var restReadout: some View {
            let summary = history.summary(in: range)
            let dates = summary.map { NativeNetWorthHistoryText.period(from: $0.first, to: $0.last, locale: locale) }
            if let change = summary?.change {
                NativeChartReadout(
                    label: dates.map { Text(verbatim: $0) } ?? Text.shell("Change"), money: change,
                    estimated: summary?.isEstimated ?? false,
                    signed: true, caption: Localizer(locale: locale)("Change") + " · " + currency.code)
            } else if let dates {
                Text(verbatim: dates).font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        private func selectedReadout(_ row: NativeNetWorthHistory.Row) -> some View {
            NativeChartReadout(
                label: Text(verbatim: NativeNetWorthHistoryText.date(row.date, locale: locale)), money: row.netWorth,
                estimated: row.estimates.netWorth,
                caption: NativeNetWorthHistoryText.status(
                    isCurrent: row.isCurrent, isSaved: row.isSaved, locale: locale) + " · "
                    + currency.code
            ) {
                changeLine(row)
                if !hidden {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 16) { parts(row) }
                        VStack(alignment: .leading, spacing: 4) { parts(row) }
                    }
                }
            }
        }

        @ViewBuilder private func parts(_ row: NativeNetWorthHistory.Row) -> some View {
            part("Assets", row.assets, estimated: row.estimates.assets)
            part("Liabilities", row.liabilities, estimated: row.estimates.liabilities)
        }

        private func part(_ key: LocalizedStringKey, _ money: Money?, estimated: Bool) -> some View {
            line {
                Text.shell(key).font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(money: money, estimated: estimated)
            }
        }

        private func line(@ViewBuilder content: () -> some View) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout { content() }
        }

        @ViewBuilder private func changeLine(_ row: NativeNetWorthHistory.Row) -> some View {
            if !hidden {
                let localizer = Localizer(locale: locale)
                let previous = history.rows.last { $0.date < row.date }
                let label =
                    previous.map {
                        localizer("Change since \(NativeNetWorthHistoryText.date($0.date, locale: locale))")
                    } ?? localizer("Change")
                line {
                    Text(verbatim: label).font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    OverviewAmount(money: row.change, signed: true, estimated: row.changeEstimated)
                }
            }
        }
    }
#endif
