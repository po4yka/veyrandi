#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBankImportSheet: View {
        var chosen: URL?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeSelectedFiles) private var files
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var session: NativeBankImportSession?

        var body: some View {
            NavigationStack {
                Group {
                    if let session {
                        content(session)
                    } else if files == nil {
                        Text.shell("The file could not be read.")
                    } else {
                        LumenSpinner().lumenHold()
                    }
                }
                .lumenSheetTitle("Import a bank file")
                .toolbar {
                    ToolbarItem(placement: session?.step == .review ? .topBarTrailing : .cancellationAction) {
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
            .interactiveDismissDisabled(
                session?.step == .review || session?.isReading == true || session?.canClose == false
            )
            .task {
                guard session == nil, let files else { return }
                let model = NativeBankImportSession(ledger: ledger, files: files)
                let parts = Calendar(identifier: .gregorian).dateComponents(
                    [.year, .month, .day], from: ledger.instant(referenceDate))
                if let year = parts.year, let month = parts.month, let day = parts.day {
                    do {
                        model.balanceDate = try FinancialDate(year: year, month: month, day: day)
                    } catch {
                        model.balanceDate = nil
                    }
                }
                session = model
                if let chosen { await model.open(chosen) }
            }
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

        static let contentTypes: [UTType] =
            [.commaSeparatedText, .tabSeparatedText, .plainText, .spreadsheet]
            + ["tsv", "tab", "xls", "xlsx", "ofx", "qfx", "qif"].compactMap { UTType(filenameExtension: $0) }

        var body: some View {
            LumenForm {
                Section {
                    NativeBookDestination(spaceID: session.ledger.spaceID, context: .file)
                        .accessibilityIdentifier("native.import.destination")
                    Text.shell("Choose a CSV, TSV, workbook, OFX, QFX, or QIF file. Nothing is saved until you import.")
                    Button {
                        choosing = true
                    } label: {
                        Text.shell("Choose a file")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isReading)
                    .accessibilityIdentifier("native.import.choose")
                    if let failure = session.readFailure {
                        Text.shell(Self.sentence(failure))
                            .foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.import.readFailure")
                    }
                }
                if session.isReading { LumenWaitStatus(label: "Reading", sweeps: true) }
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
            case .notATable: "This file is not a table of records. Choose a file with a row for each record."
            }
        }
    }

    struct NativeBankImportDone: View {
        let session: NativeBankImportSession
        let onDone: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var askUndo = false

        var body: some View {
            LumenForm {
                if session.undone {
                    Section {
                        Text.shell("The import is undone. The records are in Trash.")
                            .accessibilityIdentifier("native.import.undone")
                    }
                } else if let imported = session.imported {
                    Section {
                        Text.shell("Imported \(imported.readyRows.count) records.")
                            .accessibilityIdentifier("native.import.done")
                        ForEach(imported.createdAccounts) { plan in
                            LabeledContent {
                                Text(verbatim: plan.currency?.code ?? "").foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: NativeNameMask.name(plan.name, hidden: hidden))
                            }
                        }
                        if !hidden {
                            ForEach(session.importedBalances) { line in
                                NativeBankImportBalanceText(line: line, phase: .result, locale: locale)
                            }
                        }
                    } footer: {
                        if !imported.createdAccounts.isEmpty {
                            Text.shell("New accounts start with a zero opening balance.")
                        }
                    }
                    if !imported.createdRepeats.isEmpty { repeatsSection(imported.createdRepeats) }
                    undoSection
                }
                Button {
                    onDone()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule)
                .disabled(!session.canClose)
                .accessibilityIdentifier("native.import.finish")
            }
            .confirmationDialog(Text.shell("Undo this import?"), isPresented: $askUndo, titleVisibility: .visible) {
                Button(role: .destructive) {
                    Task { await session.undo() }
                } label: {
                    Text.shell("Undo import")
                }
            } message: {
                Text.shell("The records leave your accounts and totals. You can restore them from Trash.")
            }
        }

        private func repeatsSection(_ plans: [NativeImportRepeatPlan]) -> some View {
            Section {
                ForEach(plans) { plan in
                    LabeledContent {
                        Text.shell(NativeBankImportReview.cadence(plan.cadence)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text(verbatim: NativeNameMask.name(plan.name, hidden: hidden))
                    }
                }
            } header: {
                Text.shell("Repeating payments")
            }
        }

        @ViewBuilder private var undoSection: some View {
            Section {
                if let submission = session.undoSubmission {
                    if submission.failure == .conflict {
                        Text.shell("The records changed. Move them to Trash in Transactions.")
                    } else if submission.failure != nil {
                        Text.shell("Could not undo the import. Try again.")
                        Button {
                            Task { await session.retryUndo() }
                        } label: {
                            Text.shell("Retry")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(submission.isSubmitting)
                        .accessibilityIdentifier("native.import.undo.retry")
                    } else {
                        undoAction.disabled(true)
                    }
                } else if session.undoPrepareFailed {
                    Text.shell("The records changed. Move them to Trash in Transactions.")
                } else {
                    undoAction
                }
            }
        }

        private var undoAction: some View {
            Button(role: .destructive) {
                askUndo = true
            } label: {
                Text.shell("Undo import").lumenWorking(session.undoSubmission != nil)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.import.undo")
        }
    }

    struct NativeBankImportBalanceText: View {
        enum Phase { case review, result }
        let line: NativeImportBalanceLine
        let phase: Phase
        let locale: Locale

        var body: some View {
            let localizer = Localizer(locale: locale)
            let after = localizer.money(line.after)
            if let before = line.before.map({ localizer.money($0) }) {
                switch phase {
                case .review: Text.shell("\(line.name) balance after import: \(after) (now \(before))")
                case .result: Text.shell("\(line.name) balance: \(after) (was \(before))")
                }
            } else {
                Text.shell("\(line.name): \(localizer.money(Money(.zero, currency: line.after.currency))) to \(after)")
            }
        }
    }
#endif
