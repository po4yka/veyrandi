#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetCompletion: View {
        let budgetID: EntityID<Budget>
        let operationID: UUID
        let inputLocale: Locale
        let done: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var displayLocale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        var body: some View {
            LumenForm {
                Section {
                    Text.shell("Budget saved").accessibilityIdentifier("native.budget.saved")
                    if let plan = acceptedPlan { summary(plan) }
                }
                Section {
                    Button(action: done) {
                        Text.shell("Done")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.budget.done")
                }
            }
        }

        private var acceptedPlan: BudgetPlan? {
            guard let book = ledger.book,
                let receipt = book.receipt(for: operationID),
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

        @ViewBuilder
        private func limitText(_ limit: Money) -> some View {
            if let time = figures.text(limit, on: ledger.financialDay(referenceDate), as: .cost, estimated: false) {
                Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
            } else {
                Text(verbatim: Localizer(locale: inputLocale).money(limit)).monospacedDigit()
            }
        }

        private func summary(_ plan: BudgetPlan) -> some View {
            Group {
                LabeledContent {
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            plan.budget.definition.name, kind: .budget, hidden: hidden, locale: displayLocale)
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Name")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.name")
                LabeledContent {
                    Text(verbatim: plan.budget.definition.currency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.currency")
                if let limit = plan.schedule.limit {
                    LabeledContent {
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else {
                            limitText(limit)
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
