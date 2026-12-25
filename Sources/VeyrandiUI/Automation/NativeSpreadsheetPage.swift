#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSpreadsheetPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var state
        @Environment(\.nativeSelectedFiles) private var files
        @Environment(\.nativeDevicePreferences) private var preferences
        private var exportScope = NativeRecordExportScope()
        @State private var resolved: (bookmark: Data, url: URL)?
        @State private var choosing = false
        @State private var failure: Failure?
        @State private var busy = false

        private enum Failure {
            case access, file

            @MainActor var message: Text {
                switch self {
                case .access: Text.shell("Export is unavailable for this book.")
                case .file:
                    Text.shell("The file was not delivered. Check that the folder is still there, then try again.")
                }
            }
        }

        static let folderKey = "native.spreadsheet.folder"
        private static let lastKey = "native.spreadsheet.last"

        private var bookmark: Data { preferences.value(Data.self, forKey: Self.folderKey) ?? Data() }
        private var last: NativeSpreadsheetLastDelivery? {
            preferences.value(NativeSpreadsheetLastDelivery.self, forKey: Self.lastKey)
        }

        private var folder: URL? {
            guard let resolved, resolved.bookmark == bookmark else { return nil }
            return resolved.url
        }

        var body: some View {
            LumenForm {
                folderSection
                if folder != nil {
                    Section {
                        Button {
                            Task { await deliver() }
                        } label: {
                            Text.shell("Deliver this month")
                        }
                        .buttonStyle(.actionCapsule).disabled(busy || ledger.book == nil || state.amountsHidden)
                        .accessibilityIdentifier("native.sheets.deliver")
                        if !state.amountsHidden, let last, !last.fileName.isEmpty,
                            last.spaceID == ledger.spaceID.rawValue
                        {
                            LabeledContent {
                                Text(last.deliveredAt, format: .dateTime.day().month().hour().minute())
                                    .foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: last.fileName)
                            }
                            .accessibilityIdentifier("native.sheets.last")
                        }
                    } footer: {
                        Text.shell("Each month has one file. A new delivery replaces it with the current records.")
                    }
                    Section {
                        Button(role: .destructive) {
                            resolved = nil
                            failure = nil
                            preferences.set(Data?.none, forKey: Self.folderKey)
                            preferences.set(NativeSpreadsheetLastDelivery?.none, forKey: Self.lastKey)
                        } label: {
                            Text.shell("Forget folder")
                        }.buttonStyle(.actionCapsule)
                    } footer: {
                        Text.shell("Delivered files stay in the folder.")
                    }
                    .disabled(busy)
                }
                if let failure { failure.message.accessibilityIdentifier("native.sheets.failed") }
            }
            .task(id: bookmark) {
                guard let files else { failure = .file; return }
                let saved = bookmark
                let result = await NativeSpreadsheetFolder.resolve(saved, using: files)
                guard !Task.isCancelled, saved == bookmark else { return }
                if case .available(let url) = result {
                    resolved = (saved, url)
                } else {
                    resolved = nil
                    if result == .unavailable { failure = .file }
                }
            }
            .navigationTitle(Text.shell("Spreadsheet destinations")).toolbarTitleDisplayMode(.inline)
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
                guard case .success(let url) = result else { return }
                Task { await choose(url) }
            }
        }

        private func choose(_ url: URL) async {
            guard !busy, let files, !state.amountsHidden else { return }
            busy = true
            defer { busy = false }
            do {
                let data = try await files.bookmark(url)
                guard !Task.isCancelled, !state.amountsHidden else { return }
                preferences.set(data, forKey: Self.folderKey)
                preferences.set(NativeSpreadsheetLastDelivery?.none, forKey: Self.lastKey)
                resolved = (data, url)
                failure = nil
            } catch { failure = .file }
        }

        @ViewBuilder private var folderSection: some View {
            Section {
                LabeledContent {
                    if let folder {
                        if state.amountsHidden {
                            Text.shell("Name hidden")
                        } else {
                            Text(verbatim: folder.lastPathComponent)
                        }
                    } else {
                        Text.shell("None")
                    }
                } label: {
                    Text.shell("Folder")
                }
                .accessibilityIdentifier("native.sheets.folder")
                Button {
                    choosing = true
                } label: {
                    Text.shell(folder == nil ? "Choose folder" : "Change folder")
                }
                .buttonStyle(.actionCapsule).disabled(state.amountsHidden || busy)
                .accessibilityIdentifier("native.sheets.choose")
            }
        }

        private func deliver() async {
            guard !busy, let files, let folder, let book = ledger.book,
                let today = SystemSurfaceDisplay.financialDay(ledger.now(), timeZone: .current)
            else { failure = .file; return }
            let start: FinancialDate
            do {
                start = try NativeStoryMonth(containing: today).first
            } catch {
                failure = .file; return
            }
            busy = true
            defer { busy = false }
            do {
                guard let request = exportScope.request else { throw NativeSpaceAccessError.accessUnknown }
                let delivered = try await NativeSpreadsheetDelivery.deliver(
                    request, from: start, through: today, to: folder, using: files)
                preferences.set(
                    NativeSpreadsheetLastDelivery(
                        fileName: delivered.fileName, deliveredAt: delivered.deliveredAt, spaceID: book.spaceID.rawValue
                    ),
                    forKey: Self.lastKey)
                failure = nil
            } catch is NativeSpaceAccessError {
                failure = .access
            } catch { failure = .file }
        }
    }

    private struct NativeSpreadsheetLastDelivery: Codable, Sendable {
        let fileName: String
        let deliveredAt: Date
        let spaceID: UUID
    }
#endif
