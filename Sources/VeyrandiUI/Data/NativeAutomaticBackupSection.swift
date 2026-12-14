#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

    public extension EnvironmentValues {
        @Entry var nativeAutomaticBackupSession: NativeAutomaticBackupSession?
        @Entry var nativeExportedBackupFiles: (any NativeExportedBackupDeleting)?
    }

    public extension View {
        func nativeAutomaticBackup(_ session: NativeAutomaticBackupSession?, files: any NativeExportedBackupDeleting)
            -> some View
        {
            environment(\.nativeAutomaticBackupSession, session).environment(\.nativeExportedBackupFiles, files)
        }
    }

    struct NativeAutomaticBackupSection: View {
        let session: NativeAutomaticBackupSession
        @Environment(\.nativeExportedBackupFiles) private var files
        @Environment(\.nativeFileSyncSession) private var fileSync

        var body: some View {
            Section {
                lastBackup
                Toggle(isOn: enabled) {
                    VStack(alignment: .leading) {
                        Text.shell("Automatic backup")
                        Text.shell(session.settings.enabled ? "Every night at 03:00" : "Off")
                            .font(.footnote).foregroundStyle(Lumen.secondaryInk)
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
                deleteLink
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

        @ViewBuilder private var deleteLink: some View {
            if let files {
                NavigationLink {
                    NativeBackupDeletionPage(session: session, files: files)
                } label: {
                    Text.shell("Delete a backup")
                }
                .accessibilityIdentifier("native.backup.delete.open")
            }
        }

        private var lastBackup: some View {
            LabeledContent {
                if let last = session.backups.first?.createdAt {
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
