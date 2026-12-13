#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor
    struct NativeRecordExportScope: DynamicProperty {
        @Environment(\.nativeDataExportSession) private var session
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        var request: NativeRecordExport? {
            guard let session, let basis = ledger.financialRead?.basis, !shell.amountsHidden,
                sharing?.access?.allows(.export, at: ledger.now()) != false
            else { return nil }
            let ledger = ledger, shell = shell
            typealias CurrentRead = @MainActor @Sendable () async throws -> FinancialEngineRead
            let current: CurrentRead = { [weak session, weak ledger, weak shell] in
                guard let session, let ledger, let shell, session.canDisclose, !shell.amountsHidden else {
                    throw NativeSpaceAccessError.accessUnknown
                }
                let read = try await ledger.exportRead()
                let current = try await session.registry.read()
                guard current.selectedSpaceID == basis.spaceID, current.basis.principal == basis.principal,
                    current.books.contains(where: { $0.spaceID == basis.spaceID && $0.storeID == basis.storeID }),
                    session.canDisclose, !shell.amountsHidden
                else { throw NativeSpaceAccessError.accessUnknown }
                return read
            }
            return NativeRecordExport(basis: basis, access: session.access, now: ledger.now, current: current)
        }
    }

    struct NativeSpreadsheetPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var state
        @Environment(\.nativeDevicePreferences) private var preferences
        private var exportScope = NativeRecordExportScope()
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

        private static let folderKey = "native.spreadsheet.folder", lastKey = "native.spreadsheet.last"

        private var bookmark: Data { preferences.value(Data.self, forKey: Self.folderKey) ?? Data() }
        private var last: NativeSpreadsheetLastDelivery? {
            preferences.value(NativeSpreadsheetLastDelivery.self, forKey: Self.lastKey)
        }

        private var folder: URL? {
            guard case .available(let url) = NativeSpreadsheetFolder.resolve(bookmark) else { return nil }
            return url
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
                        .disabled(busy || ledger.book == nil || state.amountsHidden)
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
                        if let failure {
                            failure.message.accessibilityIdentifier("native.sheets.failed")
                        }
                    } footer: {
                        Text.shell("Each month has one file. A new delivery replaces it with the current records.")
                    }
                    Section {
                        Button(role: .destructive) {
                            preferences.set(Data?.none, forKey: Self.folderKey)
                            preferences.set(NativeSpreadsheetLastDelivery?.none, forKey: Self.lastKey)
                        } label: {
                            Text.shell("Forget folder")
                        }
                    } footer: {
                        Text.shell("Delivered files stay in the folder.")
                    }
                }
            }
            .navigationTitle(Text.shell("Spreadsheet destinations")).toolbarTitleDisplayMode(.inline)
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
                guard case .success(let url) = result else { return }
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                do {
                    preferences.set(try url.bookmarkData(), forKey: Self.folderKey)
                    preferences.set(NativeSpreadsheetLastDelivery?.none, forKey: Self.lastKey)
                } catch {
                    preferences.set(Data?.none, forKey: Self.folderKey)
                }
            }
        }

        @ViewBuilder private var folderSection: some View {
            Section {
                LabeledContent {
                    if let folder {
                        if state.amountsHidden {
                            Text.shell("Hidden")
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
                .disabled(state.amountsHidden || busy)
                .accessibilityIdentifier("native.sheets.choose")
            }
        }

        private func deliver() async {
            guard !busy, let folder, let book = ledger.book,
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
            let access = folder.startAccessingSecurityScopedResource()
            defer { if access { folder.stopAccessingSecurityScopedResource() } }
            do {
                guard let request = exportScope.request else { throw NativeSpaceAccessError.accessUnknown }
                let delivered = try await NativeSpreadsheetDelivery.deliver(
                    request, from: start, through: today, to: folder)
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
