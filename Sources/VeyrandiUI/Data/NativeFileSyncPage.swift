#if os(iOS)
    public import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiPresentation

    public extension EnvironmentValues {
        @Entry var nativeFileSyncSession: NativeFileSyncSession?
    }

    public extension View {
        func nativeFileSync(_ session: NativeFileSyncSession?) -> some View {
            environment(\.nativeFileSyncSession, session)
        }
    }

    struct NativeFileSyncPage: View {
        let session: NativeFileSyncSession
        @Environment(\.nativeAutomaticBackupSession) private var automatic
        @State private var choosing = false
        @State private var shownCode: String?

        var body: some View {
            LumenForm {
                folderSection
                if session.folder != nil {
                    fileSection
                    codeSection
                    Section {
                        Button(role: .destructive) {
                            session.forget()
                        } label: {
                            Text.shell("Forget folder")
                        }
                        .buttonStyle(.actionCapsule)
                    } footer: {
                        Text.shell("The file stays in the folder.")
                    }
                }
            }
            .navigationTitle(Text.shell("File sync")).toolbarTitleDisplayMode(.inline)
            .task {
                await automatic?.load(); await session.load()
            }
            .onDisappear { shownCode = nil }
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
                if case .success(let url) = result { Task { await session.choose(url) } }
            }
        }

        private var folderSection: some View {
            Section {
                LabeledContent {
                    if let folder = session.folder {
                        Text(verbatim: folder.lastPathComponent)
                    } else {
                        Text.shell("None")
                    }
                } label: {
                    Text.shell("Folder")
                }
                Button {
                    choosing = true
                } label: {
                    Text.shell(session.folder == nil ? "Choose folder" : "Change folder")
                        .lumenWorking(session.selecting)
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.fileSync.choose")
                if session.folderFailed { Text.shell("Could not open the folder. Choose it again.") }
            } footer: {
                Text.shell(
                    "The folder can be in iCloud Drive or another provider in Files. It gets only encrypted data.")
            }
        }

        private var fileSection: some View {
            Section {
                LabeledContent {
                    Text.shell(statusText).accessibilityIdentifier("native.fileSync.status").foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("File")
                }
                if let state = session.state {
                    LabeledContent {
                        Text(state.uploadedAt, format: .dateTime.day().month().hour().minute()).foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Uploaded from this device")
                    }
                }
                actions
                if session.failed {
                    Text.shell("The file was not written. Your records on this device did not change.")
                }
            } footer: {
                if session.status == .changedElsewhere {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Another device changed the file.")
                        Text.shell("Restore local backup makes a new space from it.")
                        Text.shell("Replace overwrites it with the records of this device.")
                    }
                } else if session.holdsEarlierRecords {
                    Text.shell("This file has the records from before the restore. Upload now replaces it.")
                } else if let automatic {
                    Text.shell(
                        automatic.settings.enabled
                            ? "Automatic backup updates this file every night."
                            : "Turn on Automatic backup to update this file every night.")
                }
            }
        }

        @ViewBuilder private var actions: some View {
            if session.status == .changedElsewhere {
                Button(role: .destructive) {
                    Task { await session.upload(replacing: true) }
                } label: {
                    Text.shell("Replace the file with this device’s data").lumenWorking(session.uploading)
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.fileSync.replace")
                NativeDataRestoreLink()
            } else {
                Button {
                    Task { await session.upload() }
                } label: {
                    Text.shell("Upload now").lumenWorking(session.uploading)
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.fileSync.upload")
            }
        }

        private var codeSection: some View {
            Section {
                if let shownCode {
                    NativeRecoveryCodeView(
                        code: shownCode, identifier: "native.fileSync.code", now: session.now)
                } else {
                    Button {
                        Task { shownCode = await session.code()?.displayText }
                    } label: {
                        Text.shell("Show the code")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.fileSync.showCode")
                }
            } footer: {
                Text.shell("Another device needs this code to restore the file. Keep it outside the folder.")
            }
        }

        private var statusText: LocalizedStringKey {
            switch session.status {
            case .upToDate: "Up to date"
            case .changedElsewhere: "Changed on another device"
            case .missing: "Missing from the folder"
            case .neverUploaded: "Not uploaded yet"
            }
        }
    }
#endif
