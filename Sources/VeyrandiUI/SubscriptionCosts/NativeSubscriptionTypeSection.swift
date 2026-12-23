#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionTypeSection: View {
        let plan: NativeSubscriptionPlan
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var types: [NativeSubscriptionTypeCost] = []
        @State private var comparison: NativeSubscriptionYearComparison?
        @State private var parts: [NativeSubscriptionTypeMonth] = []
        @State private var lines: NativeSubscriptionCumulative?
        @Figures private var figures

        var body: some View {
            Group {
                typesSection
                comparisonSection
            }
            .task(id: RefreshKey(generation: ledger.book?.generation, plan: plan, reference: referenceDate)) {
                refresh()
            }
        }

        private struct RefreshKey: Hashable {
            let generation: Revision?
            let plan: NativeSubscriptionPlan
            let reference: Date?
        }

        @ViewBuilder private var typesSection: some View {
            if !types.isEmpty {
                Section {
                    if !hidden, !parts.isEmpty { columns }
                    ForEach(types) { row in
                        LabeledContent {
                            if hidden { Text.shell("Amounts are hidden") } else { planned(row.total) }
                        } label: {
                            Text.shell(row.kind.label)
                            Text.shell("\(row.count) subscriptions")
                        }
                    }
                } header: {
                    Text.shell("By type, next 12 months")
                }
            }
        }

        @ViewBuilder private var comparisonSection: some View {
            if let comparison, !hidden {
                Section {
                    if let lines { cumulative(lines) }
                    LabeledContent {
                        planned(comparison.next)
                    } label: {
                        Text.shell("Next 12 months, planned")
                    }
                    let times = times(comparison)
                    LabeledContent {
                        if let last = times?.last {
                            Text(verbatim: last.shown).monospacedDigit().accessibilityLabel(Text(verbatim: last.spoken))
                        } else {
                            money(comparison.last)
                        }
                    } label: {
                        Text.shell("Last 12 months, recorded")
                    }
                    if let change = comparison.change {
                        LabeledContent {
                            Text(
                                verbatim: times?.change.shown ?? Localizer(locale: locale).money(change, signed: true)
                            ).monospacedDigit()
                                .foregroundStyle(Lumen.secondaryInk)
                                .accessibilityLabel(
                                    Text(
                                        verbatim: times?.change.spoken
                                            ?? Localizer(locale: locale).money(change, signed: true)))
                        } label: {
                            Text.shell("Difference")
                        }
                    }
                } header: {
                    Text.shell("Against the last 12 months")
                } footer: {
                    Text.shell(
                        "Recorded payments are expenses paid to the tracked payees. They are not linked to a charge.")
                }
            }
        }

        private var columns: some View {
            Chart(parts) { part in
                if let month = NativeFinancialDay.display(part.month) {
                    BarMark(
                        x: .value("Month", month, unit: .month), y: .value("Planned", plotted(part.total))
                    )
                    .foregroundStyle(by: .value("Type", part.kind.name(locale: locale)))
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month, count: 3)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated).shown(in: locale))
                }
            }
            .chartYAxis(.hidden)
            .frame(height: 160)
            .accessibilityHidden(true)
            .accessibilityIdentifier("native.subscription.types.columns")
        }

        private func cumulative(_ lines: NativeSubscriptionCumulative) -> some View {
            let localizer = Localizer(locale: locale)
            let next = localizer("Next 12 months, planned")
            let last = localizer("Last 12 months, recorded")
            return Chart {
                ForEach(Array(lines.next.enumerated()), id: \.offset) { index, value in
                    LineMark(x: .value("Month", index + 1), y: .value("Total", plotted(value)))
                        .foregroundStyle(by: .value("Series", next))
                }
                ForEach(Array(lines.last.enumerated()), id: \.offset) { index, value in
                    LineMark(x: .value("Month", index + 1), y: .value("Total", plotted(value)))
                        .foregroundStyle(by: .value("Series", last))
                        .lineStyle(.init(lineWidth: 2, dash: [4, 3]))
                }
            }
            .chartXScale(domain: 1...12)
            .chartYAxis(.hidden)
            .frame(height: 140)
            .accessibilityHidden(true)
            .accessibilityIdentifier("native.subscription.types.cumulative")
        }

        private func plotted(_ value: Money) -> Double {
            NativeChartValue.plotted(value)
        }

        private func money(_ value: Money) -> some View {
            Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
        }

        @ViewBuilder private func planned(_ value: Money) -> some View {
            let today = ledger.financialDay(referenceDate)
            if let today, let time = figures.text(value, on: today, as: .cost, estimated: false) {
                Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
            } else {
                money(value)
            }
        }

        private func times(
            _ comparison: NativeSubscriptionYearComparison
        ) -> (last: (shown: String, spoken: String), change: (shown: String, spoken: String))? {
            let today = ledger.financialDay(referenceDate)
            guard
                let times = figures.block({ basis in
                    let last = comparison.lastParts.flatMap { basis.flow($0).expense }
                    let next = today.flatMap { basis.hours(comparison.next, on: $0) }
                    return FigureBlock(entries: [
                        FigureEntry(
                            hours: last, money: ExactRational(comparison.last.amount), as: .level, estimated: false),
                        FigureEntry(
                            hours: NativeLifeTime.difference(next, last),
                            money: comparison.change.map { ExactRational($0.amount) }, as: .change, estimated: false),
                    ])
                })
            else { return nil }
            return (times[0].text, times[1].text)
        }

        private func refresh() {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return }
            let owners = book.planning.subscriptions
            types = NativeSubscriptionTypeCosts.typesIfAvailable(plan: plan, owners: owners) ?? []
            comparison = NativeSubscriptionTypeCosts.comparisonIfAvailable(
                plan: plan, owners: owners, ledger: book, today: today)
            parts = NativeSubscriptionTypeCosts.monthlyIfAvailable(plan: plan, owners: owners) ?? []
            lines = NativeSubscriptionTypeCosts.cumulativeIfAvailable(
                plan: plan, owners: owners, ledger: book, today: today)
        }
    }
#endif
