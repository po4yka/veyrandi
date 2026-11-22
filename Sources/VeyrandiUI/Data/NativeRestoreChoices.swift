#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The restore sources that need no file picker, and Replace: the backups of this device, the file of file
    /// sync, and the choice to replace the open space. Each fills the same fields as a chosen file.
    struct NativeRestoreChoices: View {
        let session: NativeDataRestoreSession
        @Binding var file: URL?
        @Binding var code: String
        @Binding var name: String
        @Binding var pendingID: UUID?
        @Binding var fileFailed: Bool
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeAutomaticBackupSession) private var automatic
        @Environment(\.nativeFileSyncSession) private var fileSync

        var body: some View {
            Group {
                replace
                fileSyncChoice
                ForEach(automatic?.backups ?? []) { backup in
                    Button {
                        Task { await choose(backup) }
                    } label: {
                        LabeledContent {
                            if file == backup.url { Image(systemName: "checkmark") }
                        } label: {
                            Text.shell(
                                "Backup of \(backup.createdAt, format: .dateTime.day().month().year().hour().minute())")
                        }
                    }
                    .disabled(session.hasOriginalPreparation)
                    .accessibilityIdentifier("native.data.restore.automatic")
                }
            }
            .task {
                await fileSync?.load(); await automatic?.load()
            }
        }

        @ViewBuilder private var replace: some View {
            if let current = replaceable {
                Toggle(isOn: replaceBinding(current)) { Text.shell("Replace \(current.name)") }
                    .disabled(session.hasOriginalPreparation || hidden)
                    .accessibilityIdentifier("native.data.restore.replace")
                if session.replacing != nil {
                    Text.shell(
                        "The current records of \(current.name) stay on this device as \(recoveryName(current))."
                    )
                    .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }

        @ViewBuilder private var fileSyncChoice: some View {
            if let fileSync, fileSync.fileURL != nil, fileSync.status != .neverUploaded, fileSync.status != .missing {
                Button {
                    Task { await chooseFileSync(fileSync) }
                } label: {
                    Text.shell("File in \(fileSync.folder?.lastPathComponent ?? "")")
                }
                .disabled(session.hasOriginalPreparation)
                .accessibilityIdentifier("native.data.restore.fileSync")
            }
        }

        private func choose(_ backup: NativeAutomaticBackup) async {
            guard let value = await automatic?.recoveryCode(for: backup) else { fileFailed = true; return }
            file = backup.url; code = value.displayText; pendingID = nil; fileFailed = false
        }

        /// The restore reads the file later, so it reads a local copy, not the folder of the provider.
        private func chooseFileSync(_ fileSync: NativeFileSyncSession) async {
            guard let folder = fileSync.folder, let url = fileSync.fileURL, let value = await fileSync.code(),
                fileSync.folder == folder, let copy = await Self.copyFileSync(url, in: folder)
            else { fileFailed = true; return }
            file = copy; code = value.displayText; pendingID = nil; fileFailed = false
        }

        @concurrent
        private static func copyFileSync(_ url: URL, in folder: URL) async -> URL? {
            let access = folder.startAccessingSecurityScopedResource()
            defer { if access { folder.stopAccessingSecurityScopedResource() } }
            let copy = FileManager.default.temporaryDirectory.appending(path: NativeFileSync.fileName)
            try? FileManager.default.removeItem(at: copy)
            guard (try? FileManager.default.copyItem(at: url, to: copy)) != nil else { return nil }
            return copy
        }

        /// The open space, when it can take a new name: Personal keeps its built-in name, and a member does not
        /// own a shared space.
        private var replaceable: NativeLocalBook? {
            guard let value = localBooks?.value, sharing?.access?.isMember != true,
                let book = value.books.first(where: { $0.spaceID == value.selectedSpaceID }),
                case .restored = book.location
            else { return nil }
            return book
        }

        private func recoveryName(_ book: NativeLocalBook) -> String {
            String(Localizer(locale: locale)("\(book.name) · Recovery copy").prefix(120))
        }

        private func replaceBinding(_ book: NativeLocalBook) -> Binding<Bool> {
            Binding(
                get: { session.replacing?.spaceID == book.spaceID },
                set: { replaces in
                    session.replacing = replaces ? (book.spaceID, recoveryName(book)) : nil
                    if replaces { name = book.name }
                })
        }
    }
#endif
