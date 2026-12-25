#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeCashBudgetUseForm {
        var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the amount you use and the amount left. Your entries remain available."
                )
                if prepared != nil || invalid, failure != .unknownOutcome {
                    Button {
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.budget.cash.use.failure")
        }

        var completion: some View {
            LumenForm {
                Section {
                    Text.shell(isRelease ? "Money freed up" : "Recorded spending matched")
                        .accessibilityIdentifier("native.budget.cash.use.saved")
                }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.budget.cash.use.done")
                }
            }
        }

    }

#endif
