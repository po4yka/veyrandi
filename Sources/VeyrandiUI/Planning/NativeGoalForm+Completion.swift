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
                        : "Check the goal fields and current source. Your entries remain available.")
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
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }.accessibilityIdentifier("native.goal.done")
                }
            }
        }
    }

#endif
