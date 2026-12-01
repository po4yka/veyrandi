#if os(iOS)
    public import SwiftUI
    import UniformTypeIdentifiers
    public import VeyrandiApplication
    import VeyrandiCore

    extension EnvironmentValues {
        @Entry public var nativeSpreadsheetAccess: (any NativeSpaceAccessStore)?
    }

    struct NativeSpreadsheetPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var state
        @Environment(\.nativeDevicePreferences) private var preferences
        @State private var choosing = false
        @Environment(\.nativeSpreadsheetAccess) private var spreadsheetAccess
        @State private var failure: Failure?
        private enum Failure { case access, file }
        @State private var busy = false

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
                        .disabled(busy || ledger.book == nil)
                        .accessibilityIdentifier("native.sheets.deliver")
                        if let last, !last.fileName.isEmpty, last.spaceID == ledger.spaceID.rawValue {
                            LabeledContent {
                                Text(last.deliveredAt, format: .dateTime.day().month().hour().minute())
                                    .foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: last.fileName)
                            }
                            .accessibilityIdentifier("native.sheets.last")
                        }
                        if failure == .access {
                            Text.shell("Export is unavailable for this book.")
                                .accessibilityIdentifier("native.sheets.failed")
                        } else if failure == .file {
                            Text.shell(
                                "The file was not delivered. Check that the folder is still there, then try again."
                            )
                            .accessibilityIdentifier("native.sheets.failed")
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
                } catch {
                    preferences.set(Data?.none, forKey: Self.folderKey)
                }
            }
        }

        @ViewBuilder private var folderSection: some View {
            Section {
                LabeledContent {
                    if let folder { Text(verbatim: folder.lastPathComponent) } else { Text.shell("None") }
                } label: {
                    Text.shell("Folder")
                }
                .accessibilityIdentifier("native.sheets.folder")
                Button {
                    choosing = true
                } label: {
                    Text.shell(folder == nil ? "Choose folder" : "Change folder")
                }
                .accessibilityIdentifier("native.sheets.choose")
            }
        }

        private func deliver() async {
            guard let folder, let book = ledger.book,
                let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current)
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
            let period = NativePersonalAPIRecords.dateText(start).prefix(7)
            do {
                guard let spreadsheetAccess else { throw NativeSpaceAccessError.accessUnknown }
                let rows = try NativeSpreadsheetDelivery.exportRows(
                    in: book, from: start, through: today, access: spreadsheetAccess)
                let delivered = try NativeSpreadsheetDelivery.deliver(
                    rows, book: (state.space.name, book.spaceID.rawValue), period: String(period), to: folder,
                    at: Date())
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
