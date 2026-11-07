#if os(iOS)
    import SwiftUI

    /// The record is saved and its trip or plan link is not. The retained draft keeps the retry safe.
    struct NativeEntryContextLinkFailure: View {
        let plan: Bool
        let retry: () async -> Void
        let keep: () async -> Void

        var body: some View {
            Text.shell(
                plan
                    ? "Your record is saved, but its plan link is not saved yet. Retry the link."
                    : "Your record is saved, but its trip link is not saved yet. Retry the link."
            )
            .accessibilityIdentifier("native.entry.context.failure")
            Button {
                Task { await retry() }
            } label: {
                Text.shell(plan ? "Retry plan link" : "Retry trip link")
            }
            .buttonStyle(.actionCapsule).accessibilityIdentifier("native.entry.context.retry")
            Button {
                Task { await keep() }
            } label: {
                Text.shell(plan ? "Keep record without plan" : "Keep record without trip")
            }
            .buttonStyle(.actionCapsule).accessibilityIdentifier("native.entry.context.skip")
        }
    }
#endif
