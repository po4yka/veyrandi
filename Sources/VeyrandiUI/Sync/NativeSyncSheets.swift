#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSyncKitSheet: View {
        let kit: NativeSyncRecoveryKit
        let done: () -> Void
        @State private var check = ""

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        Text(verbatim: kit.text)
                            .font(.body.monospaced())
                            .accessibilityIdentifier("native.sync.kit")
                        Button {
                            UIPasteboard.general.setItems(
                                [[UIPasteboard.typeAutomatic: kit.text]],
                                options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
                        } label: {
                            Text.shell("Copy")
                        }
                    } footer: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text.shell("Keep this kit in a safe place, such as a password manager.")
                            Text.shell("You need it to open this book on another device.")
                        }
                    }
                    Section {
                        TextField(text: $check) { Text.shell("Last 6 characters").foregroundStyle(Lumen.secondaryInk) }
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .accessibilityIdentifier("native.sync.kitCheck")
                    } header: {
                        Text.shell("Confirm that you saved it")
                    }
                }
                .navigationTitle(Text.shell("Recovery kit"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            done()
                        } label: {
                            Text.shell("Done")
                        }
                        .disabled(check.trimmingCharacters(in: .whitespaces) != String(kit.text.suffix(6)))
                        .accessibilityIdentifier("native.sync.kitDone")
                    }
                }
                .interactiveDismissDisabled()
            }
        }
    }

    struct NativeSyncJoinSheet: View {
        let session: NativeSyncSession
        @Environment(\.dismiss) private var dismiss
        @State private var text = ""

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        TextField(text: $text, axis: .vertical) {
                            Text.shell("Recovery kit").foregroundStyle(Lumen.secondaryInk)
                        }
                        .font(.body.monospaced())
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityIdentifier("native.sync.joinText")
                    } footer: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text.shell("Paste the kit from the device that turned on sync.")
                            Text.shell("A kit for another book opens that book here as a new book.")
                        }
                    }
                    if let failure = session.failure { Text.shell(NativeSyncSettings.message(failure)) }
                }
                .navigationTitle(Text.shell("Join with a recovery kit"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { if await session.join(text: text) { dismiss() } }
                        } label: {
                            Text.shell("Join")
                        }
                        .disabled(text.isEmpty || session.busy)
                        .accessibilityIdentifier("native.sync.joinConfirm")
                    }
                }
            }
        }
    }
#endif
