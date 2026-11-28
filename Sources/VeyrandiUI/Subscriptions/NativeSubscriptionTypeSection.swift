#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
                            if hidden { Text.shell("Amounts are hidden") } else { money(row.total) }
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
                        money(comparison.next)
                    } label: {
                        Text.shell("Next 12 months, planned")
                    }
                    LabeledContent {
                        money(comparison.last)
                    } label: {
                        Text.shell("Last 12 months, recorded")
                    }
                    if let change = comparison.change {
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).money(change, signed: true)).monospacedDigit()
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Difference")
                        }
                    }
                } header: {
                    Text.shell("Against the last 12 months")
                } footer: {
                    Text.shell(
                        "Recorded payments are expenses of the tracked payees. They are not linked to a charge.")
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
                    AxisValueLabel(format: .dateTime.month(.abbreviated).locale(locale))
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
            NSDecimalNumber(decimal: value.amount.decimalValue).doubleValue
        }

        private func money(_ value: Money) -> some View {
            Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
        }

        private func refresh() {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return }
            let owners = book.planning.subscriptions
            do {
                types = try NativeSubscriptionTypeCosts.make(plan: plan, owners: owners)
                comparison = try NativeSubscriptionTypeCosts.comparison(
                    plan: plan, owners: owners, ledger: book, today: today)
                parts = try NativeSubscriptionTypeCosts.monthly(plan: plan, owners: owners)
                lines = try NativeSubscriptionTypeCosts.cumulative(
                    plan: plan, owners: owners, ledger: book, today: today)
            } catch {
                NativeFailureLog.record("Build subscription type costs", error)
                types = []
                comparison = nil
                parts = []
                lines = nil
            }
        }
    }
#endif
