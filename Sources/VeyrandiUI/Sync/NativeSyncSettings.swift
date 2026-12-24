#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSyncSettings: View {
        let session: NativeSyncSession
        @State private var confirmingOff = false
        @State private var joining = false
        @State private var entering = false
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeAutomaticBackupSession) private var backup

        private var isMember: Bool { sharing?.access?.isMember == true }

        var body: some View {
            LumenList {
                if let failure = session.failure {
                    Section {
                        Text.shell(
                            isMember && failure == .missingKey
                                ? "This device has no key for the book. Ask the owner for a new invitation."
                                : Self.message(failure))
                        if case .relatedConflict(let conflict) = failure { resolution(for: conflict) }
                    }
                    .accessibilityIdentifier("native.sync.failure")
                }
                NativeSyncCareSections(care: session.care, notices: session.status.notices, entering: $entering)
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
                if let kit = session.revealedKit {
                    NativeSyncKitSheet(kit: kit, care: session.care, now: session.now) { session.hideKit() }
                }
            }
            .sheet(isPresented: $joining) { NativeSyncJoinSheet(session: session) }
            .sheet(isPresented: $entering) { NativeSyncEntrySheet(care: session.care) }
            .sheet(isPresented: removalShown) { NativeSyncRemovalSheet(care: session.care) }
            .task(id: session.status) { await session.care.load(session.status) }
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
                .buttonStyle(.actionCapsule)
            }
            Button {
                Task { await session.sync(choice: .init(conflict: conflict, keepLocal: false)) }
            } label: {
                Text.shell("Keep the other device's version")
            }
            .buttonStyle(.actionCapsule)
        }

        private var removalShown: Binding<Bool> {
            Binding(
                get: { session.care.removal != nil },
                set: { shown in
                    guard !shown else { return }
                    if session.care.pending?.made == nil, session.care.pending != nil {
                        Task { await session.care.cancelRemoval() }
                    } else {
                        session.care.closeRemoval()
                    }
                })
        }

        private var kitShown: Binding<Bool> {
            Binding(get: { session.revealedKit != nil }, set: { if !$0 { session.hideKit() } })
        }

        @ViewBuilder private var disabled: some View {
            Section {
                LumenWorkButton {
                    await session.enable()
                } label: {
                    Text.shell("Turn on iCloud sync")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.enable")
                Button {
                    joining = true
                } label: {
                    Text.shell("Join with a recovery kit")
                }
                .buttonStyle(.actionCapsule)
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
            NativeSyncStartAgain(care: session.care)
        }

        @ViewBuilder private var enabled: some View {
            Section {
                if session.showsEmptyOutbox || session.status.waitingCommands > 0 || session.status.damaged > 0 {
                    LabeledContent {
                        status
                    } label: {
                        Text.shell("Status")
                    }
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
                    Text.shell("Sync now").lumenWorking(session.syncing)
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.now")
            }
            if !session.status.conflicts.isEmpty { conflicts }
            NativeSyncWaitingRecords(events: session.status.waitingEvents)
            if !isMember { ownerActions }
        }

        @ViewBuilder private var ownerActions: some View {
            Section {
                LumenWorkButton {
                    await session.showKit()
                } label: {
                    Text.shell("Show recovery kit")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.sync.showKit")
                LumenWorkButton {
                    await session.care.startRemoval()
                } label: {
                    Text.shell("Remove device")
                }
                .buttonStyle(.actionCapsule)
                .disabled(
                    session.busy || session.care.working || session.care.pending != nil
                        || !session.care.joining.isEmpty
                )
                .accessibilityIdentifier("native.sync.remove")
                Button {
                    entering = true
                } label: {
                    Text.shell("Enter a new kit or kit code")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy || session.care.working)
                .accessibilityIdentifier("native.sync.enter")
                Button(role: .destructive) {
                    confirmingOff = true
                } label: {
                    Text.shell("Turn off on this device").lumenWorking(session.turningOff)
                }
                .buttonStyle(.actionCapsule)
                .disabled(!session.canTurnOff)
                .accessibilityIdentifier("native.sync.disable")
            }
        }

    }

    extension NativeSyncSettings {
        @ViewBuilder private var status: some View {
            VStack(alignment: .trailing, spacing: 4) {
                if session.status.waitingCommands > 0 {
                    Text.shell("Changes waiting to sync: \(session.status.waitingCommands)")
                }
                if session.status.damaged > 0 {
                    Text.shell("Some iCloud records cannot be read")
                        .accessibilityIdentifier("native.sync.unreadable")
                }
                if session.showsEmptyOutbox { Text.shell("No changes waiting to send") }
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
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .accessibilityIdentifier("native.sync.conflict")
                }
            } header: {
                Text.shell("Needs review")
            }
        }

        static func message(_ failure: NativeSyncError) -> LocalizedStringKey {
            switch failure {
            case .accountUnavailable, .cloudRecoveryKeyUnavailable, .cloudCopyRemoved, .transport, .storageFull,
                .keyReplaced, .keyRecordChanged, .operationConflict, .relatedConflict:
                iCloudMessage(failure)
            case .alreadyEnabled, .notEnabled, .wrongRecoveryKit, .otherBook, .missingKey, .bookOnThisDevice:
                joinMessage(failure)
            case .heldKit, .wrongKitCode, .wholeKitNeeded, .twoCopies, .copyNotOpen, .notContinued: kitMessage(failure)
            case .accessEnded: "You no longer have access to this space. This copy stays on this device."
            case .damaged: "Some iCloud records cannot be read. Your records on this device did not change."
            case .notRebuildable:
                "This book has records without their full history, so it cannot sync."
            case .stopStored: "Sync is stopped on this device. Your records stay here."
            case .removalNotDone: "The device was not removed. The recovery kit that was shown is not valid."
            case .removalNotComplete: "The removal is not complete. Connect to the internet and try again."
            }
        }

        private static func joinMessage(_ failure: NativeSyncError) -> LocalizedStringKey {
            switch failure {
            case .alreadyEnabled: "This book is already in iCloud. Join it with its recovery kit."
            case .notEnabled: "iCloud has no copy of this book yet. Turn on sync on the device that has it."
            case .otherBook: "This recovery kit is for another book."
            case .missingKey: "This device has no key for the book. Join again with the recovery kit."
            case .bookOnThisDevice: "This book is already on this device. Open it in On this device, then join there."
            default: "This recovery kit does not open the book. Check the text and try again."
            }
        }

        private static func kitMessage(_ failure: NativeSyncError) -> LocalizedStringKey {
            switch failure {
            case .heldKit: "This device already used this recovery kit. Join with the new recovery kit."
            case .wrongKitCode: "This kit code does not match. Check it on the device that shows it and try again."
            case .wholeKitNeeded: "Enter the whole recovery kit. A kit code is not enough here."
            case .twoCopies: "This kit opens more than one copy in iCloud. Enter the whole recovery kit."
            case .copyNotOpen:
                "A copy in iCloud is not open. A device of that copy must write its key records, then try again."
            default:
                """
                This copy does not continue the copy of this device. Use Start again on this device, then join \
                with the newest kit.
                """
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
            case .keyReplaced:
                "This book has a new key in iCloud. Turn sync off, then join with its new recovery kit."
            case .keyRecordChanged: "Another device is changing the iCloud key of this book. Try again later."
            default: "iCloud is not available now. Your records are saved on this device."
            }
        }
    }

    struct NativeSyncLink: View {
        @Environment(\.nativeSyncSession) private var session
        @Environment(\.nativeAutomaticBackupSession) private var backup
        @Environment(\.nativeDataRestoreSession) private var restore

        var body: some View {
            if let session {
                NavigationLink {
                    NativeSyncSettings(session: session).settingsSheetClose()
                } label: {
                    LabeledContent {
                        Text.shell(session.status.enabled ? "Turned on" : "Turned off").foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Sync and backup")
                    }
                }
                .accessibilityIdentifier("native.settings.sync")
            } else if backup != nil || restore != nil {
                NavigationLink {
                    LumenForm {
                        if let backup {
                            NativeAutomaticBackupSection(session: backup)
                        } else {
                            Section {
                                NativeDataRestoreLink()
                            } footer: {
                                Text.shell("The example book has no backup.")
                            }
                        }
                    }
                    .navigationTitle(Text.shell("Backup")).toolbarTitleDisplayMode(.inline)
                    .settingsSheetClose()
                } label: {
                    Text.shell("Backup")
                }
                .accessibilityIdentifier("native.settings.backup")
            }
        }
    }
#endif
