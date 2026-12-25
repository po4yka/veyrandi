#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeBackupDeletionPage: View {
        let session: NativeAutomaticBackupSession
        let files: any NativeExportedBackupDeleting
        @State private var candidate: Candidate?
        @State private var choosing = false
        @State private var confirming = false
        @State private var working = false
        @State private var failed = false
        @State private var deleted = false

        private enum Candidate {
            case managed(NativeAutomaticBackup)
            case exported(NativeExportedBackupSelection)

            var name: String {
                switch self {
                case .managed(let file): file.url.lastPathComponent
                case .exported(let file): file.url.lastPathComponent
                }
            }
        }

        var body: some View {
            LumenList {
                ForEach(session.backups) { backup in
                    Button {
                        select(.managed(backup))
                    } label: {
                        VStack(alignment: .leading) {
                            Text(backup.createdAt, format: .dateTime.year().month().day().hour().minute())
                            Text(verbatim: backup.url.lastPathComponent).font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .accessibilityIdentifier("native.backup.delete.managed")
                }
                Button {
                    choosing = true
                } label: {
                    Text.shell("Choose backup file")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.backup.delete.choose")
                if failed {
                    Text.shell("The backup could not be deleted.")
                    if let candidate {
                        Button {
                            select(candidate)
                        } label: {
                            Text.shell("Retry")
                        }
                        .buttonStyle(.actionCapsule)
                    }
                } else if deleted {
                    Text.shell("Backup deleted")
                }
            }
            .disabled(working || session.busy)
            .task { await session.load() }
            .navigationTitle(Text.shell("Delete a backup"))
            .toolbarTitleDisplayMode(.inline)
            .fileImporter(
                isPresented: $choosing, allowedContentTypes: [.data], allowsMultipleSelection: false,
                onCompletion: { result in Task { await choose(result) } }, onCancellation: {}
            )
            .alert(Text.shell("Delete this backup?"), isPresented: $confirming, presenting: candidate) { selected in
                Button(role: .destructive) {
                    Task { await remove(selected) }
                } label: {
                    Text.shell("Delete")
                }
                .accessibilityIdentifier("native.backup.delete.confirm")
                Button(role: .cancel) {
                } label: {
                    Text.shell("Cancel")
                }
                .accessibilityIdentifier("native.backup.delete.cancel")
            } message: { selected in
                Text(verbatim: selected.name)
            }
        }

        private func select(_ selection: Candidate) {
            failed = false
            deleted = false
            candidate = selection
            confirming = true
        }

        private func choose(_ result: Result<[URL], any Error>) async {
            working = true
            defer { working = false }
            do {
                guard let url = try result.get().first else { return }
                select(.exported(try await files.select(url)))
            } catch {
                candidate = nil
                deleted = false
                failed = true
            }
        }

        private func remove(_ selected: Candidate) async {
            working = true
            defer { working = false }
            do {
                switch selected {
                case .managed(let backup):
                    guard await session.remove(backup) else { throw CocoaError(.fileWriteUnknown) }
                case .exported(let file):
                    try await files.remove(file)
                }
                candidate = nil
                deleted = true
                failed = false
            } catch { failed = true }
        }
    }
#endif
