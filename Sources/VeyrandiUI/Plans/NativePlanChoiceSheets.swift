#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanComparisonSheet: View {
        let plan: NativePlan
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeCurrencySession) var currencySession
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @State var months: Int
        @State var choosing: EntityID<PlanVariant>?
        @State var retry: NativeLifeRetry?

        init(plan: NativePlan) {
            self.plan = plan
            _months = State(initialValue: plan.horizonMonths)
        }

        var current: NativePlan {
            var value = life?.book?.plans.first { $0.id == plan.id } ?? plan
            value.horizonMonths = months
            return value
        }

        var result: NativePlanComparison? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let reporting = current.options.lazy.flatMap(\.costs).compactMap(\.price).first?.currency
                    ?? current.currency ?? currencySession?.value?.reportingCurrency
            else { return nil }
            return NativePlanComparison.result(
                current, read: read, cutoff: today, rates: currencySession?.value?.activeRates ?? [],
                reporting: reporting)
        }

        var body: some View {
            NavigationStack {
                LumenList {
                    Section {
                        Stepper(value: $months, in: 1...120) {
                            Text.shell("Over \(months) months")
                        }
                        .accessibilityIdentifier("native.plan.compare.months")
                    } footer: {
                        Text.shell("Both options use this one period, currency and cost scope.")
                    }
                    if let result {
                        totals(result)
                        if !plan.archived { choices(result) }
                    }
                }
                .lumenSheetTitle("Compare options")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await close() }
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.plan.compare.done")
                    }
                }
                .confirmationDialog(
                    Text.shell("Choose this option?"),
                    isPresented: Binding(get: { choosing != nil }, set: { if !$0 { choosing = nil } })
                ) {
                    Button {
                        Task { await choose() }
                    } label: {
                        Text.shell("Choose")
                    }
                    .accessibilityIdentifier("native.plan.compare.confirm")
                }
                .nativeLifeWriteFailure($retry, session: life)
            }
        }

        @ViewBuilder
        func totals(_ result: NativePlanComparison) -> some View {
            Section {
                ForEach(result.rows) { row in
                    LabeledContent {
                        if let total = row.total {
                            NativePlanAmount(value: total, meaning: .cost, today: ledger.financialDay(referenceDate))
                        } else {
                            Text.shell("Price not set")
                        }
                    } label: {
                        Text(verbatim: NativeNameMask.name(row.name, hidden: hidden))
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.compare.row.\(row.name)")
                }
                if let difference = result.difference {
                    LabeledContent {
                        NativePlanAmount(value: difference, meaning: .level, today: ledger.financialDay(referenceDate))
                    } label: {
                        Text.shell("Difference")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.compare.difference")
                }
                if !result.complete {
                    Text.shell("Partial: a price or a rate is missing.")
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.plan.compare.partial")
                }
            }
        }

        func choices(_ result: NativePlanComparison) -> some View {
            Section {
                ForEach(result.rows) { row in
                    Button {
                        choosing = row.id
                    } label: {
                        Text.shell("Choose \(NativeNameMask.name(row.name, hidden: hidden))")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.compare.choose.\(row.name)")
                }
            } footer: {
                Text.shell("Choosing changes the estimate only. It makes no purchase.")
            }
        }

        func close() async {
            if months != plan.horizonMonths, let life {
                let value = months
                _ = await life.updatePlan(plan.id, at: ledger.now()) { $0.horizonMonths = value }
            }
            dismiss()
        }

        func choose() async {
            guard let life, let option = choosing else { return }
            let id = plan.id
            let value = months
            let now = ledger.now()
            retry = await life.write { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                book.plans[index].horizonMonths = value
                book.plans[index] = try NativePlanComparison.choose(option, in: book.plans[index], at: now)
            }
            if retry == nil { dismiss() }
        }
    }

#endif
