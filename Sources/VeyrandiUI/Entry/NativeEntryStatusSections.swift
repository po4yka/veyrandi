#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The retained review and the save failure under the entry form.
    struct NativeEntryStatusSections: View {
        let entry: NativeEntrySession

        var body: some View {
            reviewSection
            failureSection
        }

        @ViewBuilder private var reviewSection: some View {
            if entry.draft?.prepared != nil {
                Section {
                    Text.shell("This reviewed command is retained until its outcome is resolved.")
                    Button {
                        Task { await entry.reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(entry.busy).accessibilityIdentifier("native.entry.reviewAgain")
                }
            }
        }

        @ViewBuilder private var failureSection: some View {
            if let failure = entry.failure {
                Section {
                    Text.shell(Self.failureKey(failure))
                        .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
                        .accessibilityIdentifier("native.entry.failure")
                }
                .id("native.entry.failure")
            }
        }

        private static func failureKey(_ failure: NativeEntrySession.Failure) -> LocalizedStringKey {
            switch failure {
            case .draftStorage: "Your draft could not be stored. Keep this form open and retry."
            case .storageFull:
                "This device is out of storage. Nothing was saved; your entry is kept. Free space, then save."
            case .invalidInput: "Check the amounts, accounts and record details. Your entries remain available."
            case .unresolved: "The save outcome is unknown. Retry the original command or check its outcome."
            case .changedSource: "The account or record changed. Review before changing this command."
            case .notSaved: "Could not save. Your entries remain available."
            }
        }
    }
#endif
