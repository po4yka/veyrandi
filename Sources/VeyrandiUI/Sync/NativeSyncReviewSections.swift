#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The devices of this person that sync the book. Another device can be removed; this one cannot.
    struct NativeSyncDevicesSection: View {
        let session: NativeSyncSession
        @State private var removing: NativeSyncDevice?

        var body: some View {
            Section {
                ForEach(session.status.devices) { device in
                    let current = device.id == session.status.deviceID
                    LabeledContent {
                        if current {
                            Text.shell("This device")
                        } else {
                            Text(device.lastSync, format: .relative(presentation: .named))
                        }
                    } label: {
                        Text(verbatim: device.name)
                    }
                    .swipeActions {
                        if !current {
                            Button(role: .destructive) {
                                removing = device
                            } label: {
                                Text.shell("Remove")
                            }
                        }
                    }
                    .contextMenu {
                        if !current {
                            Button(role: .destructive) {
                                removing = device
                            } label: {
                                Text.shell("Remove \(device.name)")
                            }
                        }
                    }
                    .accessibilityIdentifier("native.sync.device")
                }
            } header: {
                Text.shell("Devices")
            }
            .confirmationDialog(
                Text.shell("Remove this device?"), isPresented: removingShown, titleVisibility: .visible,
                presenting: removing
            ) { device in
                Button(role: .destructive) {
                    Task { await session.removeDevice(device) }
                } label: {
                    Text.shell("Remove \(device.name)")
                }
            } message: { _ in
                let effect = Text.shell("It stops sync and deletes its keys when it next connects.")
                let limit = Text.shell(
                    "Someone who has it can ignore this and keep reading and changing this space.")
                Text.shell("\(effect) \(limit)")
            }
        }

        private var removingShown: Binding<Bool> {
            Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })
        }
    }

    /// Both versions of a record that changed on two devices. The person keeps one; every device gets it.
    struct NativeSyncConflictPage: View {
        let session: NativeSyncSession
        let conflict: NativeSyncConflict
        @Environment(\.dismiss) private var dismiss
        @State private var versions: NativeSyncConflictVersions?
        @State private var loaded = false

        /// The rejected command is the version of the device where it was made.
        private var rejectedIsMine: Bool { conflict.origin == .thisDevice }

        var body: some View {
            List {
                versionsContent
                if let failure = session.failure { Text.shell(NativeSyncSettings.message(failure)) }
            }
            .navigationTitle(Text.shell("Choose a version")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.sync.conflictPage")
            .task { await load() }
        }

        @ViewBuilder private var versionsContent: some View {
            if let versions, !versions.records.isEmpty {
                ForEach(Array(versions.records.enumerated()), id: \.offset) { _, record in
                    Section {
                        version(record.rejected)
                    } header: {
                        Text.shell(rejectedIsMine ? "This device" : "Other device")
                    }
                    Section {
                        version(record.current)
                    } header: {
                        Text.shell(rejectedIsMine ? "Other device" : "This device")
                    }
                }
                Section {
                    Button {
                        Task { await keep(rejected: rejectedIsMine) }
                    } label: {
                        Text.shell("Keep this device's version")
                    }
                    .accessibilityIdentifier("native.sync.conflict.keepMine")
                    Button {
                        Task { await keep(rejected: !rejectedIsMine) }
                    } label: {
                        Text.shell("Keep the other device's version")
                    }
                    .accessibilityIdentifier("native.sync.conflict.keepOther")
                } footer: {
                    Text.shell("Every device gets the version that you keep.")
                }
                .disabled(session.busy)
            } else if loaded, versions == nil {
                // A failed read is not "the same version": closing the conflict here would drop a version unseen.
                Section {
                    Text.shell("The versions could not be read.")
                    Button {
                        Task { await load() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .accessibilityIdentifier("native.sync.conflict.retry")
                }
            } else if loaded {
                Section {
                    Text.shell("Both devices have the same version now.")
                    Button {
                        Task { await keep(rejected: false) }
                    } label: {
                        Text.shell("OK")
                    }
                    .accessibilityIdentifier("native.sync.conflict.close")
                }
            } else {
                ProgressView()
            }
        }

        @ViewBuilder private func version(_ event: LedgerEvent?) -> some View {
            if let event { NativeTransactionRow(event: event) } else { Text.shell("Deleted") }
        }

        private func load() async {
            loaded = false
            versions = await session.versions(of: conflict)
            loaded = true
        }

        private func keep(rejected: Bool) async {
            let closed = if rejected { await session.keepRejected(conflict) } else { await session.dismiss(conflict) }
            if closed { dismiss() }
        }
    }

    /// The records whose changes iCloud has not acknowledged yet.
    struct NativeSyncWaitingRecords: View {
        let events: Set<UUID>
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            let waiting = (ledger.book?.events ?? []).filter { events.contains($0.id.rawValue) }
            if !waiting.isEmpty {
                Section {
                    ForEach(waiting, id: \.id) { NativeTransactionRow(event: $0) }
                } header: {
                    Text.shell("Waiting on this device")
                }
            }
        }
    }
#endif
