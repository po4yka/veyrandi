#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetDetail: View {
        let budgetID: EntityID<Budget>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editor: BudgetEditorRoute?

        private var plan: BudgetPlan? { ledger.book?.planning.budgets.first { $0.budget.id == budgetID } }

        var body: some View {
            List {
                if let plan {
                    terms(plan)
                    periodRows(plan)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            }
            .scrollEdgeEffectStyle(.hard, for: .bottom)
            .accessibilityIdentifier("native.budget.detail")
            .navigationTitle(
                Text(
                    verbatim: NativePlanningOwnerLabel.text(
                        plan?.budget.definition.name ?? "", kind: .budget, hidden: hidden, locale: locale))
            )
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let plan, plan.budget.metadata.state.isActive {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            if let input = try? NativeBudgetInput(editing: plan) { editor = .init(input: input) }
                        } label: {
                            Text.shell("Edit")
                        }
                        .accessibilityIdentifier("native.budget.edit")
                    }
                }
            }
            .sheet(item: $editor) { route in NativeBudgetForm(input: route.input, locale: locale, draft: nil) }
        }

        private func terms(_ plan: BudgetPlan) -> some View {
            Section {
                Text.shell("Expense limit").font(.footnote).foregroundStyle(
                    Color("ShellSecondaryLabel", bundle: .module))
                LabeledContent {
                    Text(verbatim: plan.budget.definition.currency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                amount("Limit", plan.schedule.limit)
                LabeledContent {
                    NativeBudgetCycleLabel(cycle: plan.schedule.cycle).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Repeat every")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.budget.schedule")
                date("Anchor date", plan.schedule.anchor)
                date("Horizon end", plan.schedule.horizon.end)
                Text.shell(rolloverTitle(plan.schedule.rollover.mode))
                if plan.schedule.rollover.cap != nil { amount("Rollover cap", plan.schedule.rollover.cap) }
            }
        }

        @ViewBuilder private func periodRows(_ plan: BudgetPlan) -> some View {
            if let results = results(for: plan) {
                ForEach(plan.periods, id: \.id) { period in
                    Section {
                        if let result = results.first(where: { $0.period == period.id }) {
                            if hidden {
                                Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                            } else if result.isComplete {
                                quantity(
                                    "Spending", result.spending,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".spending")
                                quantity(
                                    "Outgoing carry", result.carry,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".carry")
                                quantity(
                                    "Remaining", result.remaining,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".remaining")
                            } else {
                                Text.shell("Budget source inputs are incomplete.").foregroundStyle(Color.primary)
                            }
                        } else {
                            Text.shell("Unavailable").foregroundStyle(Color.primary)
                        }
                    } header: {
                        dateRange(period.definition.dates)
                            .accessibilityIdentifier(
                                "native.budget.period." + period.id.rawValue.uuidString + ".header")
                    }
                }
            } else {
                Text.shell("Budget source inputs are incomplete.")
            }
        }

        private func quantity(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, identifier: String
        ) -> some View {
            let projection = value.flatMap { try? NativeBudgetAnalysis.displayAmount($0) }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let projection {
                    Text(
                        verbatim: (projection.quantization.wasRounded ? "≈ " : "")
                            + Localizer(locale: locale).money(projection.money)
                    ).monospacedDigit().foregroundStyle(Color.primary)
                        .accessibilityIdentifier(identifier + ".value")
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title).accessibilityIdentifier(identifier + ".label")
            }
        }

        private func results(for plan: BudgetPlan) -> [BudgetPeriodCalculation]? {
            guard let read = ledger.financialRead, let day = NativeFinancialDay.current() else { return nil }
            return (try? NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: day))?.calculation.value
        }

        @ViewBuilder private func dateRange(_ range: FinancialDateRange) -> some View {
            let start = NativeFinancialDay.display(range.start)
            let end = NativeFinancialDay.display(range.end)
            if let start, let end {
                Text(
                    verbatim: start.formatted(.dateTime.locale(locale).year().month().day()) + " – "
                        + end.formatted(.dateTime.locale(locale).year().month().day())
                ).foregroundStyle(Color.primary)
            }
        }

        private func amount(_ title: LocalizedStringKey, _ money: Money?) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let money {
                    Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit().foregroundStyle(
                        Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
        }

        private func date(_ title: LocalizedStringKey, _ day: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(day) {
                    Text(date, format: .dateTime.year().month().day()).foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
        }

        private func rolloverTitle(_ mode: RolloverMode) -> LocalizedStringKey {
            switch mode {
            case .none: "No rollover"
            case .positiveOnly: "Positive rollover"
            case .signed: "Signed rollover"
            }
        }
    }

    struct BudgetEditorRoute: Identifiable {
        let input: NativeBudgetInput
        var id: UUID { input.operationID }
    }
#endif
