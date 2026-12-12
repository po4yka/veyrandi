#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeEntryToolbar: ToolbarContent {
        let entry: NativeEntrySession
        let close: () -> Void
        let askToLeave: (_ returningToChooser: Bool) -> Void

        @ToolbarContentBuilder var body: some ToolbarContent {
            if entry.saved {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        close()
                    } label: {
                        Label {
                            Text.shell("Done")
                        } icon: {
                            Image(systemName: "checkmark")
                        }
                    }
                    .accessibilityIdentifier("native.entry.done")
                }
            } else {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        askToLeave(false)
                    } label: {
                        Label {
                            Text.shell("Cancel")
                        } icon: {
                            Image(systemName: "xmark")
                        }
                    }
                    .disabled(entry.busy).accessibilityIdentifier("native.entry.cancel")
                }
                if entry.draft?.original == nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            askToLeave(true)
                        } label: {
                            Label {
                                Text.shell("Entry method")
                            } icon: {
                                Image(systemName: "square.grid.2x2")
                            }
                            .labelStyle(.titleOnly)
                        }
                        .accessibilityLabel(Text.shell("Choose method"))
                        .disabled(entry.busy)
                    }
                }
            }
        }
    }
#endif
