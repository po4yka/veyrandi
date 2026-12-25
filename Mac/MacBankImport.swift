import SwiftUI
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiPersistence
import VeyrandiPresentation

struct MacBankImport: View {
    let ledger: MacLedger
    let close: () -> Void
    let droppedFile: URL?
    @State private var session: NativeBankImportSession
    @State private var choosing = false
    @State private var pickerFailed = false
    @State private var confirmingUndo = false
    @State private var working = false
    @Environment(\.amountsHidden) private var hidden

    init(ledger: MacLedger, source: NativeLedgerSession, droppedFile: URL?, close: @escaping () -> Void) {
        self.ledger = ledger
        self.close = close
        self.droppedFile = droppedFile
        _session = State(initialValue: NativeBankImportSession(ledger: source, files: NativeSelectedFiles()))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Import a bank file").font(Font.allo(.body, weight: .medium))
                if let book = ledger.books.first(where: { $0.spaceID == session.ledger.spaceID }) {
                    Text(verbatim: book.name).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") {
                    working = true
                    Task {
                        await session.submission?.close()
                        await session.undoSubmission?.close()
                        close()
                    }
                }.keyboardShortcut(.cancelAction).disabled(working || !session.canClose)
            }
            if hidden {
                ContentUnavailableView("Amounts hidden", systemImage: "eye.slash")
            } else {
                content
                    .disabled(working || session.isReading)
                HStack {
                    if session.isReading || session.isEvaluating || working { ProgressView().controlSize(.small) }
                    if let file = session.file { Text(verbatim: file.name).lineLimit(1).truncationMode(.middle) }
                    Spacer()
                    actions
                }.disabled(working || session.isReading || session.isEvaluating)
            }
        }
        .padding()
        .fileImporter(isPresented: $choosing, allowedContentTypes: Self.types) { result in
            guard case .success(let url) = result else { pickerFailed = true; return }
            pickerFailed = false
            Task { await session.open(url) }
        }
        .confirmationDialog("Undo this import?", isPresented: $confirmingUndo) {
            Button("Undo import", role: .destructive) { submit(undo: true) }
        }
        .task {
            session.balanceDate = MacFinancialDateText.localDay(Date())
            if let droppedFile, session.file == nil { await session.open(droppedFile) }
        }
    }

    private static let types = ["csv", "tsv", "tab", "txt", "xlsx", "xls", "ofx", "qfx", "qif"]
        .compactMap { UTType(filenameExtension: $0) }

    @ViewBuilder private var content: some View {
        if session.step == .done {
            result
        } else if let file = session.file {
            HSplitView {
                if session.step == .map {
                    MacBankMapping(session: session, file: file).frame(minWidth: 285, idealWidth: 365)
                }
                if let preview = session.preview {
                    MacBankRows(session: session, preview: preview)
                        .disabled(session.isEvaluating || session.submission != nil)
                } else if session.isEvaluating {
                    ProgressView()
                } else {
                    ContentUnavailableView("Check the columns", systemImage: "tablecells")
                }
            }
            if session.prepareFailed {
                Text("The book changed. Check the preview again.")
            } else if session.submission?.failure != nil {
                Text("Could not confirm the import. Retry to check the same operation.")
            }
        } else {
            ContentUnavailableView {
                Label("Choose a statement", systemImage: "square.and.arrow.down")
            } description: {
                Text("CSV, TSV, Excel, OFX, QFX, QIF")
                if session.readFailure != nil || pickerFailed {
                    Text("Could not read the file. Choose an unlocked statement with transactions.")
                }
            } actions: {
                Button("Choose file…") { choosing = true }.keyboardShortcut(.defaultAction)
            }
        }
        if session.file != nil && (session.readFailure != nil || pickerFailed) {
            Text("Could not read the new file. The previous file is still open.")
        }
    }

    @ViewBuilder private var actions: some View {
        switch session.step {
        case .file: EmptyView()
        case .map:
            Button("Choose file…") { choosing = true }
            Button("Review records") { session.showReview() }.disabled(session.preview == nil)
        case .review:
            Button("Back") {
                working = true
                Task {
                    await session.backToMap(); working = false
                }
            }.disabled(!session.canClose)
            if session.submission != nil {
                Button("Retry") { submit(undo: false) }.disabled(!ledger.canSave)
            } else {
                Button("Import ready records") { submit(undo: false) }
                    .disabled(!ledger.canSave || session.preview?.canCommit != true)
            }
        case .done:
            if !session.undone {
                if session.undoSubmission != nil {
                    Button("Retry") { submit(undo: true) }.disabled(!ledger.canSave)
                } else {
                    Button("Undo import") { confirmingUndo = true }.disabled(!ledger.canSave)
                }
            }
        }
    }

    private var result: some View {
        VStack {
            if session.undone {
                Label("Import undone", systemImage: "arrow.uturn.backward.circle")
            } else if let imported = session.imported {
                Label("Import complete", systemImage: "checkmark.circle")
                LabeledContent("Imported records", value: imported.readyRows.count, format: .number)
                List(session.importedBalances) { line in MacBankBalance(line: line) }
                if session.undoPrepareFailed || session.undoSubmission?.failure != nil {
                    Text("Could not undo the import. Check the records and retry.")
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func submit(undo: Bool) {
        guard !working else { return }
        working = true
        Task {
            defer { working = false }
            guard ledger.session === session.ledger, ledger.canSave, !hidden else { return }
            await ledger.changeRecords {
                if undo {
                    if session.undoSubmission == nil { await session.undo() } else { await session.retryUndo() }
                } else {
                    if session.submission == nil { await session.commit() } else { await session.retry() }
                }
                let submission = undo ? session.undoSubmission : session.submission
                if submission?.failure == .unknownOutcome, let pending = submission?.pending {
                    ledger.entrySession?.recover(pending.operationID, in: session.ledger)
                    close()
                }
                return submission?.saved == true
            }
        }
    }
}
