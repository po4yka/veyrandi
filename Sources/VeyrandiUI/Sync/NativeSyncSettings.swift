#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSyncSettings: View {
        let session: NativeSyncSession
        @Environment(\.locale) private var locale
        @State private var confirmingOff = false
        @State private var joining = false
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeAutomaticBackupSession) private var backup

        private var isMember: Bool { sharing?.access?.isMember == true }

        var body: some View {
            LumenList {
                if let failure = session.failure {
                    Section {
                        Text.shell(Self.message(failure))
                        if case .relatedConflict(let conflict) = failure { resolution(for: conflict) }
                    }
                    .accessibilityIdentifier("native.sync.failure")
                }
                if session.status.enabled { enabled } else { disabled }
                if ProcessInfo.processInfo.isLowPowerModeEnabled, session.status.enabled {
                    Section {
                        Text.shell("Low Power Mode is on. Sync runs after a change and when you tap Sync now.")
                    }
                    .accessibilityIdentifier("native.sync.lowPower")
                }
                if session.status.enabled { NativeSyncDevicesSection(session: session) }
                if let backup { NativeAutomaticBackupSection(session: backup) }
            }
            .navigationTitle(Text.shell("Sync and backup"))
            .accessibilityIdentifier("native.sync")
            .sheet(isPresented: kitShown) {
                if let kit = session.revealedKit { NativeSyncKitSheet(kit: kit) { session.hideKit() } }
            }
            .sheet(isPresented: $joining) { NativeSyncJoinSheet(session: session) }
            .confirmationDialog(Text.shell("Turn off iCloud sync on this device?"), isPresented: $confirmingOff) {
                Button(role: .destructive) {
                    Task { await session.disable() }
                } label: {
                    Text.shell("Turn off")
                }
            } message: {
                Text.shell(
                    "The book stays on this device and in iCloud. To turn sync on again, you need the recovery kit.")
            }
        }

        @ViewBuilder private func resolution(for conflict: NativeRelatedConflict) -> some View {
            if conflict.canPublish {
                Button {
                    Task { await session.sync(choice: .init(conflict: conflict, keepLocal: true)) }
                } label: {
                    Text.shell("Keep this device's version")
                }
            }
            Button {
                Task { await session.sync(choice: .init(conflict: conflict, keepLocal: false)) }
            } label: {
                Text.shell("Keep the other device's version")
            }
        }

        private var kitShown: Binding<Bool> {
            Binding(get: { session.revealedKit != nil }, set: { if !$0 { session.hideKit() } })
        }

        @ViewBuilder private var disabled: some View {
            Section {
                Button {
                    Task { await session.enable() }
                } label: {
                    Text.shell("Turn on iCloud sync")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.enable")
                Button {
                    joining = true
                } label: {
                    Text.shell("Join with a recovery kit")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.join")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text.shell("Records are encrypted on this device before they go to iCloud.")
                    Text.shell(
                        "Only your devices with the recovery kit can read them. Without it, nobody can, not even Apple."
                    )
                }
            }
        }

        @ViewBuilder private var enabled: some View {
            Section {
                LabeledContent {
                    status
                } label: {
                    Text.shell("Status")
                }
                LabeledContent {
                    if isMember {
                        Text.shell("The owner's iCloud")
                    } else {
                        Text.shell("Your private iCloud database")
                    }
                } label: {
                    Text.shell("Stored in")
                }
                if let last = session.status.lastSync {
                    LabeledContent {
                        Text(last, format: .relative(presentation: .named)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Last sync")
                    }
                }
                Button {
                    Task { await session.sync() }
                } label: {
                    Text.shell("Sync now")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.now")
                if session.busy { ProgressView() }
            }
            if !session.status.conflicts.isEmpty { conflicts }
            NativeSyncWaitingRecords(events: session.status.waitingEvents)
            if !isMember { ownerActions }
        }

        @ViewBuilder private var ownerActions: some View {
            Section {
                Button {
                    Task { await session.showKit() }
                } label: {
                    Text.shell("Show recovery kit")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.showKit")
                Button(role: .destructive) {
                    confirmingOff = true
                } label: {
                    Text.shell("Turn off on this device")
                }
                .disabled(!session.canTurnOff)
                .accessibilityIdentifier("native.sync.disable")
            }
        }

        @ViewBuilder private var status: some View {
            VStack(alignment: .trailing, spacing: 4) {
                if session.status.waitingCommands > 0 {
                    Text.shell("Changes waiting to sync: \(session.status.waitingCommands)")
                }
                if session.status.damaged > 0 {
                    Text.shell("Some iCloud records cannot be read")
                        .accessibilityIdentifier("native.sync.unreadable")
                }
                if session.status.waitingCommands == 0 && session.status.damaged == 0 {
                    Text.shell("Up to date")
                }
            }
        }

        private var conflicts: some View {
            Section {
                ForEach(session.status.conflicts) { conflict in
                    NavigationLink {
                        NativeSyncConflictPage(session: session, conflict: conflict)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text.shell("A record changed on two devices")
                            Text(conflict.committedAt, format: .dateTime.day().month().hour().minute())
                                .font(.caption).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .accessibilityIdentifier("native.sync.conflict")
                }
            } header: {
                Text.shell("Needs review")
            }
        }

    }

    extension NativeSyncSettings {
        static func message(_ failure: NativeSyncError) -> LocalizedStringKey {
            switch failure {
            case .accountUnavailable, .cloudRecoveryKeyUnavailable, .cloudCopyRemoved, .transport, .storageFull,
                .deviceRemoved, .keyReplaced, .operationConflict, .relatedConflict:
                iCloudMessage(failure)
            case .accessEnded: "You no longer have access to this space. This copy stays on this device."
            case .alreadyEnabled: "This book is already in iCloud. Join it with its recovery kit."
            case .notEnabled: "iCloud has no copy of this book yet. Turn on sync on the device that has it."
            case .wrongRecoveryKit: "This recovery kit does not open the book. Check the text and try again."
            case .otherBook: "This recovery kit is for another book."
            case .damaged: "Some iCloud records cannot be read. Your records on this device did not change."
            case .missingKey: "This device has no key for the book. Join again with the recovery kit."
            case .bookOnThisDevice: "This book is already on this device. Open it in On this device, then join there."
            case .notRebuildable:
                "This book has records without their full history, so it cannot sync."
            }
        }

        private static func relatedTitle(_ object: NativeRelatedObject) -> LocalizedStringKey {
            switch object {
            case .life: "Life tools"
            case .overview: "Overview"
            case .purchases: "Purchases"
            case .attachments, .blob: "Attachments"
            }
        }

        private static func iCloudMessage(_ failure: NativeSyncError) -> LocalizedStringKey {
            switch failure {
            case .relatedConflict(let conflict): relatedTitle(conflict.object)
            case .operationConflict: "A record changed on two devices"
            case .accountUnavailable: "Sign in to iCloud in Settings to sync."
            case .cloudRecoveryKeyUnavailable:
                "The iCloud recovery key is unavailable. Keep your recovery kit. Your changes are saved on this device."
            case .cloudCopyRemoved:
                "This iCloud account has no copy of this book. Your records stay here. Turn sync off and on to resync."
            case .storageFull: "Your iCloud storage is full. Changes wait on this device until there is space."
            case .deviceRemoved:
                "This device was removed from sync. Its records stay here. To sync again, join with the recovery kit."
            case .keyReplaced:
                "This book has a new key in iCloud. Turn sync off, then join with its new recovery kit."
            default: "iCloud is not available now. Your records are saved on this device."
            }
        }
    }

    private struct NativeSyncKitSheet: View {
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

    private struct NativeSyncJoinSheet: View {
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

    struct NativeSyncLink: View {
        @Environment(\.nativeSyncSession) private var session
        @Environment(\.nativeAutomaticBackupSession) private var backup

        var body: some View {
            if let session {
                NavigationLink {
                    NativeSyncSettings(session: session)
                } label: {
                    LabeledContent {
                        Text.shell(session.status.enabled ? "Turned on" : "Turned off").foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Sync and backup")
                    }
                }
                .accessibilityIdentifier("native.settings.sync")
            } else if let backup {
                NavigationLink {
                    List { NativeAutomaticBackupSection(session: backup) }
                        .navigationTitle(Text.shell("Backup"))
                } label: {
                    Text.shell("Backup")
                }
                .accessibilityIdentifier("native.settings.backup")
            }
        }
    }
#endif
