#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeMoveToGoalSection: View {
        let session: NativePurchaseSession
        let wait: NativePurchaseWait
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @PurchaseText private var text
        @State private var goal: EntityID<SavingsGoal>?
        @State private var route: NativeMoveToGoalRoute?
        @State private var opened: NativeMoveToGoalRoute?

        var body: some View {
            Section {
                if let moved = wait.movedToGoal {
                    let amount = text.amount(moved.amount, as: .level)
                    LabeledContent {
                        Text(verbatim: amount.shown).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                            .accessibilityLabel(Text(verbatim: amount.spoken))
                            .accessibilityIdentifier("native.purchases.wait.moved")
                    } label: {
                        Text.shell("Moved to goal")
                    }
                } else if goals.isEmpty {
                    Text.shell("No goal uses the currency of this price.")
                } else {
                    LumenPicker(selection: $goal) {
                        Text.shell("Choose a goal").tag(EntityID<SavingsGoal>?.none)
                        ForEach(goals, id: \.goal.id) {
                            Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.goal.id))
                        }
                    } label: {
                        Text.shell("Goal")
                    }
                    .accessibilityIdentifier("native.purchases.wait.goal")
                    Button {
                        open()
                    } label: {
                        Text.shell("Move to goal")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(goal == nil)
                    .accessibilityIdentifier("native.purchases.wait.moveToGoal").nativeWriteControl()
                    .sheet(item: $route, onDismiss: record) { route in
                        NativeGoalAssignmentForm(
                            input: route.input, locale: locale, draft: nil,
                            amount: NativeOverviewInputText.number(wait.price.amount, locale: locale))
                    }
                }
            } header: {
                Text.shell("Move to goal")
            } footer: {
                Text.shell("The skipped price is an estimate. Only money you set aside for a goal and confirm counts.")
            }
        }

        private var goals: [(goal: SavingsGoal, source: NativeGoalSource, name: String)] {
            guard let book = ledger.book else { return [] }
            return book.planning.goals.compactMap { goal in
                guard goal.metadata.state.isActive,
                    let target = book.planning.targets.first(where: { $0.id == goal.target.id }),
                    target.definition.target?.currency == wait.price.currency,
                    let source = NativeGoalSource.ifValid(goal: goal, target: target)
                else { return nil }
                return (goal, source, target.name)
            }
        }

        private func open() {
            if opened != nil { return record() }
            guard let goal, let source = goals.first(where: { $0.goal.id == goal })?.source,
                let today = ledger.financialDay(referenceDate)
            else { return }
            let value = NativeMoveToGoalRoute(
                input: .init(goal: source, cutoff: today, timeZoneIdentifier: TimeZone.current.identifier),
                opened: ledger.now())
            opened = value
            route = value
        }

        private func record() {
            guard let route = opened, let book = ledger.book else { return }
            let target = route.input.goal.goal.target
            let saved =
                book.planning.allocations.first { $0.id == route.input.allocationID }
                ?? book.planning.allocations.filter {
                    $0.target == target && $0.metadata.createdAt >= route.opened
                        && $0.metadata.state.hasFinancialEffect
                }.max { $0.metadata.createdAt < $1.metadata.createdAt }
            guard let saved else {
                opened = nil
                return
            }
            let moved = NativeMovedToGoal(allocation: saved.id, amount: saved.assignment.money)
            Task {
                let marked = await session.update { book in
                    guard let index = book.waits.firstIndex(where: { $0.id == wait.id }) else { return }
                    book.waits[index].movedToGoal = moved
                }
                if marked { opened = nil }
            }
        }
    }

    struct NativeMoveToGoalRoute: Identifiable {
        let id = UUID()
        let input: NativeGoalAssignmentInput
        let opened: Date
    }
#endif
