#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    /// Import a bank file: choose the file, map its columns, review the rows, then import (F-023).
    struct NativeBankImportSheet: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var session: NativeBankImportSession?

        var body: some View {
            NavigationStack {
                Group {
                    if let session {
                        content(session)
                    } else {
                        ProgressView()
                    }
                }
                .navigationTitle(Text.shell("Import statement"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            if session?.step == .done {
                                dismiss()
                            } else {
                                Task { if await session?.reviewAgain() != false { dismiss() } }
                            }
                        } label: {
                            Text.shell(session?.step == .done ? "Done" : "Cancel")
                        }
                        .disabled(session?.canClose == false)
                        .accessibilityIdentifier("native.import.close")
                    }
                }
            }
            .interactiveDismissDisabled(session?.step == .review || session?.isReading == true)
            .task { if session == nil { session = NativeBankImportSession(ledger: ledger) } }
        }

        @ViewBuilder private func content(_ session: NativeBankImportSession) -> some View {
            switch session.step {
            case .file: NativeBankImportFileStep(session: session)
            case .map: NativeBankImportMap(session: session)
            case .review: NativeBankImportReview(session: session)
            case .done: NativeBankImportDone(session: session) { dismiss() }
            }
        }
    }

    struct NativeBankImportFileStep: View {
        let session: NativeBankImportSession
        @State private var choosing = false

        /// Delimited text, workbooks, and bank files. A type that the system does not know is matched by extension.
        static let contentTypes: [UTType] =
            [.commaSeparatedText, .tabSeparatedText, .plainText, .spreadsheet]
            + ["tsv", "tab", "xls", "xlsx", "ofx", "qfx", "qif"].compactMap { UTType(filenameExtension: $0) }

        var body: some View {
            Form {
                Section {
                    Text.shell("Choose a CSV, TSV, workbook, OFX, QFX, or QIF file. Nothing is saved until you import.")
                    Button {
                        choosing = true
                    } label: {
                        Text.shell("Choose a file")
                    }
                    .disabled(session.isReading)
                    .accessibilityIdentifier("native.import.choose")
                    if session.isReading {
                        ProgressView()
                    }
                    if let failure = session.readFailure {
                        Text.shell(Self.sentence(failure))
                            .foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.import.readFailure")
                    }
                }
            }
            .fileImporter(
                isPresented: $choosing, allowedContentTypes: Self.contentTypes, allowsMultipleSelection: false
            ) { result in
                guard case .success(let urls) = result, let url = urls.first else { return }
                Task { await session.open(url) }
            }
        }

        static func sentence(_ failure: NativeBankFileError) -> LocalizedStringKey {
            switch failure {
            case .unsupportedFormat: "This file type cannot be imported."
            case .unreadable: "The file could not be read."
            case .lockedWorkbook: "This workbook is protected. Remove the password and try again."
            case .noTransactions: "The statement has no transactions."
            case .noRecords: "The history file has no records."
            case .empty: "The file has no rows."
            }
        }
    }

    struct NativeBankImportDone: View {
        let session: NativeBankImportSession
        let onDone: () -> Void

        var body: some View {
            Form {
                if let imported = session.imported {
                    Section {
                        Text.shell("Imported \(imported.readyRows.count) records.")
                            .accessibilityIdentifier("native.import.done")
                        ForEach(imported.createdAccounts) { plan in
                            LabeledContent {
                                Text(verbatim: plan.currency?.code ?? "")
                            } label: {
                                Text(verbatim: plan.name)
                            }
                        }
                    } footer: {
                        if !imported.createdAccounts.isEmpty {
                            Text.shell("New accounts start with a zero opening balance.")
                        }
                    }
                }
                Button {
                    onDone()
                } label: {
                    Text.shell("Done")
                }
            }
        }
    }
#endif
