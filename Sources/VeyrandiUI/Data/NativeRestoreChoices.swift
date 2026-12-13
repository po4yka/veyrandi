#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRestoreChoices: View {
        let session: NativeDataRestoreSession
        @Binding var file: NativeRestoreFile?
        @Binding var code: String
        @Binding var name: String
        @Binding var pendingID: UUID?
        @Binding var fileFailed: Bool
        @Binding var selection: UUID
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
                            if file?.url == backup.url { Image(systemName: "checkmark") }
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
                    .font(.footnote).foregroundStyle(Lumen.secondaryInk)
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
            let request = UUID()
            selection = request
            let value = await automatic?.recoveryCode(for: backup)
            guard selection == request, session.canDisclose, !session.isBusy, !session.hasOriginalPreparation else {
                return
            }
            guard let value else { fileFailed = true; return }
            file = NativeRestoreFile(url: backup.url); code = value.displayText; pendingID = nil; fileFailed = false
        }

        private func chooseFileSync(_ fileSync: NativeFileSyncSession) async {
            let request = UUID()
            selection = request
            do {
                let staged = try await fileSync.restoreFile()
                guard selection == request, session.canDisclose, !session.isBusy, !session.hasOriginalPreparation
                else { return }
                file = staged.file
                code = staged.code.displayText
                pendingID = nil
                fileFailed = false
            } catch {
                if selection == request { fileFailed = true }
            }
        }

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
