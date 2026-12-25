import Foundation
import VeyrandiApplication
import VeyrandiPresentation

struct NativeRestoreSelection {
    private(set) var request: UUID?
    private(set) var file: NativeRestoreFile?
    private(set) var pendingID: UUID?
    private(set) var failed = false
    var code = ""

    init(pendingID: UUID? = nil) {
        self.pendingID = pendingID
    }

    var canReview: Bool { request == nil && !code.isEmpty && (pendingID != nil || file != nil) }

    mutating func begin() -> UUID {
        let id = UUID()
        self = Self()
        request = id
        return id
    }

    mutating func complete(_ id: UUID, file: NativeRestoreFile?, code: String = "") {
        guard request == id else { return }
        request = nil
        self.file = file
        failed = file == nil
        self.code = failed ? "" : code
    }

    mutating func cancel(_ id: UUID) {
        guard request == id else { return }
        self = Self()
    }

    mutating func conceal() {
        request = nil
        code = ""
    }
}

#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeRestoreChoices: View {
        let session: NativeDataRestoreSession
        @Binding var selection: NativeRestoreSelection
        @Binding var name: String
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
                    let selected = selection.file?.url == backup.url
                    Button {
                        let request = selection.begin()
                        Task { await choose(backup, request: request) }
                    } label: {
                        HStack {
                            Text.shell(
                                "Backup of \(backup.createdAt, format: .dateTime.day().month().year().hour().minute())")
                            Spacer()
                            if selected {
                                Image(systemName: "checkmark").foregroundStyle(Lumen.secondaryInk)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .disabled(session.hasOriginalPreparation)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("native.data.restore.automatic")
                }
            }
        }

        @ViewBuilder private var replace: some View {
            if let current = replaceable {
                let labels = NativeLocalBookLabels(validating: localBooks?.value?.books ?? [])
                let title = NativeLocalBookLabels.spaceName(current, labels: labels, hidden: hidden, locale: locale)
                Toggle(isOn: replaceBinding(current)) { Text.shell("Replace \(title)") }
                    .disabled(session.hasOriginalPreparation || hidden)
                    .accessibilityIdentifier("native.data.restore.replace")
                if session.replacing != nil {
                    Text.shell(
                        "The current records of \(title) stay on this device as \(recoveryName(title))."
                    )
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private var fileSyncChoice: some View {
            if let fileSync, fileSync.fileURL != nil, fileSync.status != .neverUploaded, fileSync.status != .missing {
                Button {
                    let request = selection.begin()
                    Task { await chooseFileSync(fileSync, request: request) }
                } label: {
                    if hidden {
                        Text.shell("Backup file")
                    } else {
                        Text.shell("File in \(fileSync.folder?.lastPathComponent ?? "")")
                    }
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.hasOriginalPreparation)
                .accessibilityIdentifier("native.data.restore.fileSync")
            }
        }

        private func choose(_ backup: NativeAutomaticBackup, request: UUID) async {
            let value = await automatic?.recoveryCode(for: backup)
            guard canChoose else { selection.cancel(request); return }
            guard let value else { selection.complete(request, file: nil); return }
            selection.complete(request, file: NativeRestoreFile(url: backup.url), code: value.displayText)
        }

        private func chooseFileSync(_ fileSync: NativeFileSyncSession, request: UUID) async {
            do {
                let staged = try await fileSync.restoreFile()
                guard canChoose else { selection.cancel(request); return }
                selection.complete(request, file: staged.file, code: staged.code.displayText)
            } catch is CancellationError {
                selection.cancel(request)
            } catch {
                selection.complete(request, file: nil)
            }
        }

        private var canChoose: Bool {
            !Task.isCancelled && session.canDisclose && !session.isBusy && !session.hasOriginalPreparation
        }

        private var replaceable: NativeLocalBook? {
            guard let value = localBooks?.value, sharing?.access?.isMember != true,
                let book = value.books.first(where: { $0.spaceID == value.selectedSpaceID }),
                case .restored = book.location
            else { return nil }
            return book
        }

        private func recoveryName(_ title: String) -> String {
            String(Localizer(locale: locale)("\(title) · Recovery copy").prefix(120))
        }

        private func replaceBinding(_ book: NativeLocalBook) -> Binding<Bool> {
            Binding(
                get: { session.replacing?.spaceID == book.spaceID },
                set: { replaces in
                    session.replacing = replaces ? (book.spaceID, recoveryName(book.name)) : nil
                    if replaces { name = book.name }
                })
        }
    }
#endif
