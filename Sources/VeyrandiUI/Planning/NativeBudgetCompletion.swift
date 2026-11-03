#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The accepted budget after a save: the values of the receipt of `operationID`, not of the draft.
    struct NativeBudgetCompletion: View {
        let budgetID: EntityID<Budget>
        let operationID: UUID
        let inputLocale: Locale
        let done: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var displayLocale

        var body: some View {
            Form {
                Section {
                    Text.shell("Budget saved").accessibilityIdentifier("native.budget.saved")
                    if let plan = acceptedPlan { summary(plan) }
                }
                Section {
                    Button(action: done) {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.budget.done")
                }
            }
        }

        private var acceptedPlan: BudgetPlan? {
            guard let book = ledger.book,
                let receipt = book.journal.first(where: { $0.command.identity.operationID == operationID }),
                let operation = receipt.command.operations.first(where: {
                    if case .budget(let value) = $0 { value.budget.id == budgetID } else { false }
                }), case .budget(let recorded) = operation
            else { return nil }
            let target = LedgerEntityReference.budget(.init(spaceID: book.spaceID, id: budgetID))
            let revision = book.revisions.first { $0.command.id == receipt.result.id && $0.target == target }?.revision
            return book.planning.budgets.first {
                $0.budget.id == budgetID && $0.budget.metadata.revision == revision
            }
                ?? recorded
        }

        private func summary(_ plan: BudgetPlan) -> some View {
            Group {
                LabeledContent {
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            plan.budget.definition.name, kind: .budget, hidden: hidden, locale: displayLocale))
                } label: {
                    Text.shell("Name")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.name")
                LabeledContent {
                    Text(verbatim: plan.budget.definition.currency.code)
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.currency")
                if let limit = plan.schedule.limit {
                    LabeledContent {
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else {
                            Text(verbatim: Localizer(locale: inputLocale).money(limit)).monospacedDigit()
                        }
                    } label: {
                        Text.shell("Limit")
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.limit")
                }
            }
        }
    }
#endif
