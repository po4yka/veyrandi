#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication

    public extension EnvironmentValues {
        @Entry var nativeAutomaticBackupSession: NativeAutomaticBackupSession?
    }

    public extension View {
        func nativeAutomaticBackup(_ session: NativeAutomaticBackupSession?) -> some View {
            environment(\.nativeAutomaticBackupSession, session)
        }
    }

    /// The Backup group of Sync and backup: the last backup, the nightly switch, Back up now, and Restore.
    struct NativeAutomaticBackupSection: View {
        let session: NativeAutomaticBackupSession
        @Environment(\.nativeFileSyncSession) private var fileSync

        var body: some View {
            Section {
                lastBackup
                Toggle(isOn: enabled) {
                    VStack(alignment: .leading) {
                        Text.shell("Automatic backup")
                        Text.shell(session.settings.enabled ? "Every night at 03:00" : "Off")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.backup.automatic")
                Button {
                    Task { await session.backUpNow() }
                } label: {
                    Text.shell("Back up now")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.backup.now")
                if session.busy { ProgressView() }
                NativeDataRestoreLink()
                if let fileSync {
                    NavigationLink {
                        NativeFileSyncPage(session: fileSync)
                    } label: {
                        Text.shell("File sync")
                    }
                    .accessibilityIdentifier("native.fileSync.open")
                }
                if session.backupFailed || session.settings.lastFailure != nil {
                    Text.shell("The last backup failed. The earlier backups are kept.")
                        .accessibilityIdentifier("native.backup.failed")
                } else if session.saveFailed {
                    Text.shell("The change could not be saved. Try again.")
                        .accessibilityIdentifier("native.backup.saveFailed")
                }
            } header: {
                Text.shell("Backup")
            } footer: {
                Text.shell(
                    "Off by default. An automatic backup is encrypted and stays on this device. The last 7 stay.")
            }
            .task { await session.load() }
        }

        private var lastBackup: some View {
            LabeledContent {
                if let last = session.settings.lastBackup {
                    Text(last, format: .dateTime.day().month().hour().minute())
                } else {
                    Text.shell("No backup yet")
                }
            } label: {
                Text.shell("Encrypted backup")
            }
            .accessibilityIdentifier("native.backup.last")
        }

        private var enabled: Binding<Bool> {
            Binding(get: { session.settings.enabled }, set: { value in Task { await session.setEnabled(value) } })
        }
    }
#endif
