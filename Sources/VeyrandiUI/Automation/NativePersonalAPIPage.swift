#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePersonalAPIPage: View {
        let store: NativePersonalAPIStore
        let now: @Sendable () -> Date
        @Environment(\.amountsHidden) private var hidden
        @State private var grants: [NativePersonalAPIGrant] = []
        @State private var creating = false
        @State private var revoking: NativePersonalAPIGrant?
        @State private var failed = false

        var body: some View {
            LumenForm {
                Section {
                    if grants.isEmpty { Text.shell("No tokens").foregroundStyle(Lumen.secondaryInk) }
                    ForEach(grants) { grant in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: NativeNameMask.name(grant.name, hidden: hidden))
                            Text.shell(state(grant)).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                        .swipeActions {
                            if grant.revokedAt == nil {
                                Button(role: .destructive) {
                                    revoking = grant
                                } label: {
                                    Text.shell("Revoke")
                                }
                                .tint(ShellTint.destructive)
                            }
                        }
                        .accessibilityIdentifier("native.api.grant")
                    }
                    Button {
                        creating = true
                    } label: {
                        Label {
                            Text.shell("New token")
                        } icon: {
                            Image(systemName: "plus")
                        }
                    }
                    .accessibilityIdentifier("native.api.new")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Shortcuts actions use a token to read records or open an expense for review.")
                        Text.shell("Nothing leaves this device unless your shortcut sends it.")
                    }
                }
                if failed { Text.shell("The tokens could not be changed.") }
            }
            .navigationTitle(Text.shell("Personal data API")).toolbarTitleDisplayMode(.inline)
            .onAppear(perform: reload)
            .sheet(isPresented: $creating, onDismiss: reload) { NativePersonalAPINewToken(store: store, now: now) }
            .confirmationDialog(
                Text.shell("Revoke this token?"), isPresented: revokingShown, titleVisibility: .visible,
                presenting: revoking
            ) { grant in
                Button(role: .destructive) {
                    do { try store.revoke(grant.id, at: now()); failed = false } catch { failed = true }
                    reload()
                } label: {
                    Text.shell("Revoke")
                }
            } message: { _ in
                Text.shell("Shortcuts that use it stop at once.")
            }
        }

        private var revokingShown: Binding<Bool> {
            Binding(get: { revoking != nil }, set: { if !$0 { revoking = nil } })
        }

        private func reload() { grants = store.grants() }

        private func state(_ grant: NativePersonalAPIGrant) -> LocalizedStringKey {
            if grant.revokedAt != nil { return "Revoked" }
            if grant.expiresAt <= now() { return "Expired" }
            return grant.scope == .read
                ? "Read · until \(grant.expiresAt, format: .dateTime.day().month().year())"
                : "Read and add · until \(grant.expiresAt, format: .dateTime.day().month().year())"
        }
    }

    private struct NativePersonalAPINewToken: View {
        let store: NativePersonalAPIStore
        let now: @Sendable () -> Date
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @State private var name = ""
        @State private var scope = NativePersonalAPIScope.read
        @State private var days = 30
        @State private var issued: NativePersonalAPIIssued?
        @State private var failed = false
        @State private var replacing = false

        var body: some View {
            NavigationStack {
                LumenForm {
                    tokenForm
                }
                .lumenSheetTitle("New token")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        if issued == nil {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Cancel")
                            }
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        if issued == nil {
                            Button {
                                create()
                            } label: {
                                Text.shell("Create")
                            }
                            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .accessibilityIdentifier("native.api.create")
                        } else {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                        }
                    }
                }
                .interactiveDismissDisabled(issued != nil)
            }
            .confirmationDialog(Text.shell("Replace the token file?"), isPresented: $replacing) {
                Button(role: .destructive) {
                    create(replacingUnreadable: true)
                } label: {
                    Text.shell("Replace tokens")
                }
            } message: {
                Text.shell(
                    """
                    The token file cannot be read. Continue to make a new token and revoke the earlier tokens.
                    """)
            }
        }

        private func create(replacingUnreadable: Bool = false) {
            do {
                guard let book = localBooks?.value?.selectedSpaceID else {
                    failed = true
                    return
                }
                if replacingUnreadable {
                    issued = try store.replaceUnreadable(
                        name: name, scope: scope, lifetime: .days(days), book: book.rawValue, at: now())
                } else {
                    issued = try store.issue(
                        name: name, scope: scope, lifetime: .days(days), book: book.rawValue, at: now())
                }
                failed = false
            } catch NativeAutomationSealError.invalid {
                replacing = true
            } catch { failed = true }
        }

        @ViewBuilder private var tokenForm: some View {
            if let issued {
                Section {
                    Text(verbatim: issued.token).font(Font.allo(.body).monospacedDigit()).textSelection(.enabled)
                        .accessibilityIdentifier("native.api.token")
                    Button {
                        UIPasteboard.general.setItems(
                            [[UIPasteboard.typeAutomatic: issued.token]],
                            options: [.localOnly: true, .expirationDate: now().addingTimeInterval(120)])
                    } label: {
                        Text.shell("Copy")
                    }
                    .buttonStyle(.actionCapsule)
                } footer: {
                    Text.shell("This token is shown only now. Keep it in the shortcut that uses it.")
                }
            } else {
                Section {
                    TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.api.name")
                    LumenPicker(selection: $scope) {
                        Text.shell("Read").tag(NativePersonalAPIScope.read)
                        Text.shell("Read and add").tag(NativePersonalAPIScope.readAndAdd)
                    } label: {
                        Text.shell("Rights")
                    }
                    LumenPicker(selection: $days) {
                        Text.shell("30 days").tag(30)
                        Text.shell("90 days").tag(90)
                        Text.shell("1 year").tag(365)
                    } label: {
                        Text.shell("Expires after")
                    }
                } footer: {
                    if failed { Text.shell("The token could not be made.") }
                }
            }
        }

    }
#endif
