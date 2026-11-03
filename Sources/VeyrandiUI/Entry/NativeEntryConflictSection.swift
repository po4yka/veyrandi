#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Another change to this record was saved first, for example on another device of a shared book. The person
    /// chooses which version stays; nothing merges silently.
    struct NativeEntryConflictSection: View {
        let entry: NativeEntrySession
        let amounts: NativeEntryAmounts?
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            if let current = entry.editConflict, !entry.saved {
                Section {
                    if current.metadata.state.isActive && !current.isEditableInEntryForm {
                        Text.shell("This record changed in a way that this form cannot edit.")
                    } else if current.metadata.state.isActive {
                        Text.shell("This record changed after you opened it.")
                        NativeTransactionRow(event: current).accessibilityLabel(Text.shell("Saved version"))
                        Button {
                            Task { await entry.keepMine(amounts: amounts) }
                        } label: {
                            Text.shell("Keep mine")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(entry.busy)
                        .accessibilityIdentifier("native.entry.conflict.keepMine")
                    } else {
                        Text.shell("This record was removed after you opened it.")
                    }
                    Button(role: .destructive) {
                        Task { if await entry.discard() { dismiss() } }
                    } label: {
                        Text.shell("Keep the other change")
                    }
                    .disabled(entry.busy)
                    .accessibilityIdentifier("native.entry.conflict.keepOther")
                } header: {
                    Text.shell("Edit conflict")
                }
                .accessibilityIdentifier("native.entry.conflict")
            }
        }
    }
#endif
