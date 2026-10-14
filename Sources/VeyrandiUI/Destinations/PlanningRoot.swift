#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Planning reads saved schedules from the same accepted generation as its financial inputs.
    struct PlanningRoot: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @State private var editor: BudgetEditorRoute?
        @State private var goalEditor: GoalEditorRoute?
        @State private var cashEditor: CashBudgetEditorRoute?

        var body: some View {
            List {
                Section {
                    Button {
                        if let day = NativeFinancialDay.current(), let end = try? day.adding(days: 365) {
                            editor = .init(input: .init(spaceID: ledger.spaceID, anchor: day, horizonEnd: end))
                        }
                    } label: {
                        Text.shell("New budget")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(ledger.financialRead == nil)
                    .accessibilityIdentifier("native.budget.new")
                    newCashBudgetButton
                    if ledger.book?.planning.budgets.isEmpty == true {
                        Text.shell("No budget records yet").accessibilityIdentifier("shell.empty.planning")
                    }
                    ForEach(ledger.book?.planning.budgets ?? [], id: \.budget.id) { plan in
                        NavigationLink {
                            if plan.budget.definition.mode == .cashAssignment {
                                NativeCashBudgetDetail(budgetID: plan.budget.id)
                            } else {
                                NativeBudgetDetail(budgetID: plan.budget.id)
                            }
                        } label: {
                            Text(verbatim: plan.budget.definition.name)
                        }
                        .accessibilityIdentifier(
                            (plan.budget.definition.mode == .cashAssignment
                                ? "native.budget.cash.row." : "native.budget.row.") + plan.budget.id.rawValue.uuidString
                        )
                    }
                } header: {
                    Text.shell("Budgets")
                }
                goalsSection
            }
            .accessibilityIdentifier("shell.root.planning")
            .rootChrome(for: .planning)
            .sheet(item: $editor) { route in NativeBudgetForm(input: route.input, locale: locale) }
            .sheet(item: $goalEditor) { route in NativeGoalForm(input: route.input, locale: locale) }
            .sheet(item: $cashEditor) { route in NativeCashBudgetForm(input: route.input, locale: locale) }
        }
        private var newCashBudgetButton: some View {
            Button {
                if let day = NativeFinancialDay.current(), let end = try? day.adding(days: 13) {
                    var input = NativeCashBudgetInput(spaceID: ledger.spaceID, anchor: day, horizonEnd: end)
                    input.cycle = .weeks(1)
                    cashEditor = .init(input: input)
                }
            } label: {
                Text.shell("New cash budget")
            }
            .buttonStyle(.actionCapsule)
            .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.budget.cash.new")
        }

        private var goalsSection: some View {
            Section {
                Button {
                    goalEditor = .init(input: .init(spaceID: ledger.spaceID))
                } label: {
                    Text.shell("New goal")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.goal.new")
                ForEach(ledger.book?.planning.goals ?? [], id: \.id) { goal in
                    NavigationLink {
                        NativeGoalDetail(goalID: goal.id)
                    } label: {
                        Text(verbatim: ledger.book?.planning.targets.first { $0.id == goal.target.id }?.name ?? "")
                    }
                    .accessibilityIdentifier("native.goal.row.\(goal.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Goals")
            }
        }

    }
#endif
