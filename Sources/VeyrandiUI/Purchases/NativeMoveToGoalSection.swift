#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Move to goal for a skipped purchase (F-262): the existing goal funding review with the last price filled in.
    /// The not-spent estimate and the moved funding stay two separate totals.
    struct NativeMoveToGoalSection: View {
        let session: NativePurchaseSession
        let wait: NativePurchaseWait
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var goal: EntityID<SavingsGoal>?
        @State private var route: NativeMoveToGoalRoute?
        /// The opened review; the sheet clears `route` before its dismissal action runs.
        @State private var opened: NativeMoveToGoalRoute?

        var body: some View {
            Section {
                if let moved = wait.movedToGoal {
                    LabeledContent {
                        Text(verbatim: NativePurchaseText(locale: locale, hidden: hidden).money(moved.amount))
                            .monospacedDigit()
                    } label: {
                        Text.shell("Moved to goal")
                    }
                } else if goals.isEmpty {
                    Text.shell("No goal uses the currency of this price.")
                } else {
                    Picker(selection: $goal) {
                        Text.shell("Choose a goal").tag(EntityID<SavingsGoal>?.none)
                        ForEach(goals, id: \.goal.id) { Text(verbatim: $0.name).tag(Optional($0.goal.id)) }
                    } label: {
                        Text.shell("Goal")
                    }
                    .accessibilityIdentifier("native.purchases.wait.goal")
                    Button {
                        open()
                    } label: {
                        Text.shell("Move to goal")
                    }
                    .disabled(goal == nil)
                    .accessibilityIdentifier("native.purchases.wait.moveToGoal").nativeWriteControl()
                    // On the row, not the Section: on a Section a modifier applies to its header, rows, and footer,
                    // and the sheet closes itself.
                    .sheet(item: $route, onDismiss: record) { route in
                        NativeGoalAssignmentForm(
                            input: route.input, locale: locale, draft: nil,
                            amount: NativeOverviewInputText.number(wait.price.amount, locale: locale))
                    }
                }
            } header: {
                Text.shell("Move to goal")
            } footer: {
                Text.shell("The skipped price is an estimate. Only a confirmed goal funding counts as moved.")
            }
        }

        /// Active goals whose target is in the currency of the price.
        private var goals: [(goal: SavingsGoal, source: NativeGoalSource, name: String)] {
            guard let book = ledger.book else { return [] }
            return book.planning.goals.compactMap { goal in
                guard goal.metadata.state.isActive,
                    let target = book.planning.targets.first(where: { $0.id == goal.target.id }),
                    target.definition.target?.currency == wait.price.currency,
                    let source = try? NativeGoalSource(goal: goal, target: target)
                else { return nil }
                return (goal, source, target.name)
            }
        }

        private func open() {
            if opened != nil { return record() }
            guard let goal, let source = goals.first(where: { $0.goal.id == goal })?.source,
                let today = NativeFinancialDay.current(referenceDate)
            else { return }
            let value = NativeMoveToGoalRoute(
                input: .init(goal: source, cutoff: today, timeZoneIdentifier: TimeZone.current.identifier),
                opened: Date())
            opened = value
            route = value
        }

        /// Records the allocation that the review saved: the one of the input, or the newest one of the goal made
        /// after the sheet opened (a reviewed-again input gets a new identity).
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
                // A failed mark keeps the review, so the next tap marks the same funding and opens no second one.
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
