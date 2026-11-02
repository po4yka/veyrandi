#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The planned 12 months by subscription type, and the next 12 months against the payments that the records
    /// hold for the last 12 months (F-064). Amounts stay in the plot currency; no rate is assumed.
    struct NativeSubscriptionTypeSection: View {
        let plan: NativeSubscriptionPlan
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var types: [NativeSubscriptionTypeCost] = []
        @State private var comparison: NativeSubscriptionYearComparison?

        var body: some View {
            Group {
                if !types.isEmpty {
                    Section {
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
                if let comparison, !hidden {
                    Section {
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
            .task(id: ledger.book?.generation) { refresh() }
        }

        private func money(_ value: Money) -> some View {
            Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
        }

        private func refresh() {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return }
            let owners = book.planning.subscriptions
            types = (try? NativeSubscriptionTypeCosts.make(plan: plan, owners: owners)) ?? []
            comparison = try? NativeSubscriptionTypeCosts.comparison(
                plan: plan, owners: owners, ledger: book, today: today)
        }
    }
#endif
