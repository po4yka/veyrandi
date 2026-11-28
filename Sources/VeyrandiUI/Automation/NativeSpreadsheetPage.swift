#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSpreadsheetPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var state
        @AppStorage("native.spreadsheet.folder") private var bookmark = Data()
        @AppStorage("native.spreadsheet.lastFile") private var lastFile = ""
        @AppStorage("native.spreadsheet.lastDate") private var lastDate = 0.0
        @AppStorage("native.spreadsheet.lastSpace") private var lastSpace = ""
        @State private var choosing = false
        @State private var failed = false
        @State private var busy = false

        private var folder: URL? {
            var stale = false
            guard !bookmark.isEmpty else { return nil }
            do {
                return try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
            } catch {
                NativeFailureLog.record("spreadsheet folder bookmark resolve", error)
                return nil
            }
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
                        if !lastFile.isEmpty, lastSpace == ledger.spaceID.rawValue.uuidString {
                            LabeledContent {
                                Text(
                                    Date(timeIntervalSince1970: lastDate),
                                    format: .dateTime.day().month().hour().minute()
                                ).foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: lastFile)
                            }
                            .accessibilityIdentifier("native.sheets.last")
                        }
                        if failed {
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
                            bookmark = Data(); lastFile = ""; lastDate = 0; lastSpace = ""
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
                    bookmark = try url.bookmarkData()
                } catch {
                    NativeFailureLog.record("spreadsheet folder bookmark", error)
                    bookmark = Data()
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
                let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current),
                let start = FinancialDate(checkedYear: today.year, month: today.month, day: 1)
            else { failed = true; return }
            busy = true
            defer { busy = false }
            let access = folder.startAccessingSecurityScopedResource()
            defer { if access { folder.stopAccessingSecurityScopedResource() } }
            let rows = NativePersonalAPIRecords.rows(in: book, from: start, through: today)
            let period = NativePersonalAPIRecords.dateText(start).prefix(7)
            do {
                let delivered = try NativeSpreadsheetDelivery.deliver(
                    rows, book: (state.space.name, book.spaceID.rawValue), period: String(period), to: folder,
                    at: Date())
                lastFile = delivered.fileName; lastDate = delivered.deliveredAt.timeIntervalSince1970
                lastSpace = book.spaceID.rawValue.uuidString; failed = false
            } catch { failed = true }
        }
    }
#endif
