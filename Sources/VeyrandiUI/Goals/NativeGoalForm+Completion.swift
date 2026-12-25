#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeGoalForm {
        var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the goal fields and the current data. Your entries remain available.")
                if prepared != nil, failure != .unknownOutcome {
                    Button {
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }.buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.goal.failure")
        }

        var completion: some View {
            LumenForm {
                Section { Text.shell("Goal saved").accessibilityIdentifier("native.goal.saved") }
                Section {
                    if let source = newGoal {
                        Button {
                            openFirstSetAside(source)
                        } label: {
                            Text.shell("Set aside money now")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.goal.saved.assign").nativeWriteControl()
                    }
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }.buttonStyle(.actionCapsule).accessibilityIdentifier("native.goal.done")
                }
            }
            .sheet(
                item: $firstSetAside, onDismiss: { dismiss() },
                content: { route in NativeGoalAssignmentForm(input: route.input, locale: inputLocale, draft: nil) })
        }

        private var newGoal: NativeGoalSource? {
            guard input.original == nil, let id = prepared?.source.goal.id,
                let goal = ledger.book?.planning.goals.first(where: { $0.id == id }),
                let target = ledger.book?.planning.targets.first(where: { $0.id == goal.target.id }),
                goal.metadata.state.isActive, target.metadata.state.isActive
            else { return nil }
            return NativeGoalSource.ifValid(goal: goal, target: target)
        }

        private func openFirstSetAside(_ source: NativeGoalSource) {
            guard let day = ledger.financialDay(ledger.now()) else { return }
            var assignment = NativeGoalAssignmentInput(
                goal: source, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
            assignment.source = source.goal.account.map { .accountUnit($0) } ?? .pool
            firstSetAside = .init(input: assignment)
        }
    }

#endif
