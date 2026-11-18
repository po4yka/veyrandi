#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Analysis runs: every run that the person can open, from the Ask AI lead or Settings > AI analysis.
    struct NativeAnalysisRunsPage: View {
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale

        var body: some View {
            List {
                if let session { NativeAnalysisHistorySection(session: session) }
            }
            .navigationTitle(Text.shell("Analysis runs"))
            .toolbarTitleDisplayMode(.inline)
            .task {
                guard let session, !session.isRunning else { return }
                let language = session.language ?? (locale.language.languageCode == .russian ? .russian : .english)
                await session.load(spaceID: ledger.spaceID, language: language)
            }
        }
    }

    struct NativeAnalysisHistorySection: View {
        let session: NativeAnalysisSession
        var body: some View {
            Section {
                if session.history.isEmpty { Text.shell("No analysis history yet") }
                ForEach(session.history, id: \.prepared.request.run.id) { record in
                    NavigationLink {
                        NativeAnalysisHistoryDetail(runID: record.prepared.request.run.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            NativeConversationQuestionText(question: record.prepared.request.conversation.question)
                                .lineLimit(2)
                            Text.shell(LocalizedStringKey(record.statusKey))
                            Text(
                                record.prepared.capturedAt,
                                format: .dateTime.year().month().day().hour().minute().second()
                            )
                            .font(.caption).foregroundStyle(Color.primary)
                            .accessibilityIdentifier(
                                "native.analysis.history.capturedAt.\(record.prepared.request.run.id.rawValue)")
                        }
                    }
                    .accessibilityIdentifier("native.analysis.history.run.\(record.prepared.request.run.id.rawValue)")
                }
            } footer: {
                NavigationLink {
                    NativeAnalysisTrashPage()
                } label: {
                    Text.shell("AI history Trash")
                }
                .accessibilityIdentifier("native.analysis.history.trash")
            }
        }
    }

    struct NativeAnalysisHistoryDetail: View {
        let runID: EntityID<AnalysisRun>
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(\.dismiss) private var dismiss
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var delivery: NativeAnalysisDelivery?
        @State private var exporting = false
        @State private var askDelete = false

        private var record: NativeAnalysisRecord? {
            if case .saved(let record, _) = delivery { record } else { nil }
        }

        var body: some View {
            List {
                if let delivery {
                    NativeAnalysisDeliverySection(
                        delivery: delivery, headerIdentifier: "native.analysis.history.detail",
                        askAgain: record.map { record in { ask(record) } })
                    if let record {
                        NativeAnalysisRunInspectionSection(record: record, thread: session?.history ?? [record])
                        actions(record)
                    }
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Text.shell("Analysis run"))
            .toolbarTitleDisplayMode(.inline)
            .task { delivery = await session?.historyRecord(runID: runID) }
            .sheet(isPresented: $exporting) { if let record { NativeAnalysisExportSheet(record: record) } }
            .confirmationDialog(
                Text.shell("Delete this run?"), isPresented: $askDelete, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { if await session?.trash(runID: runID) == true { dismiss() } }
                } label: {
                    Text.shell("Delete")
                }
                .accessibilityIdentifier("native.analysis.history.delete.confirm")
            } message: {
                Text.shell(
                    "The run stays in AI history Trash for 30 days. The provider keeps its own copy under its rules.")
            }
        }

        /// Ask again leaves the run as it is and sends its question as a new request in Ask AI.
        private func ask(_ record: NativeAnalysisRecord) {
            shell.askAgain(record.prepared.request.conversation.question)
        }

        @ViewBuilder private func actions(_ record: NativeAnalysisRecord) -> some View {
            Section {
                if record.answer != nil {
                    Button {
                        exporting = true
                    } label: {
                        Text.shell("Export")
                    }
                    .accessibilityIdentifier("native.analysis.history.export")
                }
                Button(role: .destructive) {
                    askDelete = true
                } label: {
                    Text.shell("Delete")
                }
                .disabled(session?.isRunning == true)
                .accessibilityIdentifier("native.analysis.history.delete")
            }
        }
    }

    /// Runs in Trash: each returns until its thirty days end, then it is gone.
    struct NativeAnalysisTrashPage: View {
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(\.locale) private var locale

        var body: some View {
            List {
                if let session {
                    if session.trashed.isEmpty { Text.shell("Trash is empty") }
                    ForEach(session.trashed, id: \.record.prepared.request.run.id) { item in
                        let id = item.record.prepared.request.run.id
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                NativeConversationQuestionText(
                                    question: item.record.prepared.request.conversation.question
                                )
                                .lineLimit(2)
                                let until = item.until.formatted(.dateTime.day().month().year().locale(locale))
                                Text.shell("Deleted for good after \(until)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native.analysis.trash.run.\(id.rawValue)")
                            Spacer()
                            Button {
                                Task { await session.restore(runID: id) }
                            } label: {
                                Text.shell("Restore")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityIdentifier("native.analysis.trash.restore.\(id.rawValue)")
                        }
                    }
                }
            }
            .navigationTitle(Text.shell("AI history Trash"))
            .toolbarTitleDisplayMode(.inline)
            .task { await session?.loadTrash() }
        }
    }

    /// States what an export holds before the share sheet opens. Hidden mode exports no amount and no account name.
    struct NativeAnalysisExportSheet: View {
        let record: NativeAnalysisRecord
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        LabeledContent {
                            Text.shell("The app you choose")
                        } label: {
                            Text.shell("Recipient")
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text.shell("Exported data")
                            Text.shell(
                                hidden
                                    ? "The period. The question, amounts and account names are hidden."
                                    : """
                                    The question, the accounts, the period, the checked answer with its amounts and \
                                    the evidence.
                                    """
                            )
                            .font(.footnote).foregroundStyle(.secondary)
                        }
                        Text.shell("No key and no unchecked text.").font(.footnote).foregroundStyle(.secondary)
                    }
                    if let text = NativeAnalysisExport.text(record, hidden: hidden, locale: locale) {
                        ShareLink(item: text) { Text.shell("Export") }
                            .accessibilityIdentifier("native.analysis.export.share")
                    }
                }
                .navigationTitle(Text.shell("Export this run"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.analysis.export")
        }
    }

    /// The plain text of an exported run. It holds only the checked answer, never the raw reply of the model.
    enum NativeAnalysisExport {
        static func text(_ record: NativeAnalysisRecord, hidden: Bool, locale: Locale) -> String? {
            guard let answer = record.answer else { return nil }
            let say = Localizer(locale: locale)
            let prepared = record.prepared
            let accounts = prepared.facts.map {
                NativeAnalysisAccountPresentation.name($0.accountName, hidden: hidden, locale: locale)
            }
            let window = prepared.spending.window.current
            func day(_ value: FinancialDate) -> String {
                NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year().locale(locale)) ?? ""
            }
            var lines = [
                say("Veyrandi analysis run"),
                // A typed question can hold an amount or an account name, so hidden mode exports neither.
                say("Question") + ": " + (hidden ? say("Question hidden") : prepared.request.conversation.question),
                say("Accounts") + ": " + accounts.joined(separator: ", "),
                say("Period") + ": " + day(window.start) + " – " + day(window.end),
                say("Model") + ": " + (prepared.model.provider.map { $0.name + " · " } ?? "") + prepared.model.modelID,
                "",
            ]
            guard !hidden else { return (lines + [say("Amounts are hidden")]).joined(separator: "\n") }
            for sentence in answer.sentences {
                lines.append(
                    sentence.parts.map {
                        switch $0 {
                        case .text(let text): text
                        case .amount(let money): say.money(money)
                        }
                    }.joined())
                for evidence in sentence.evidence {
                    switch evidence {
                    case .value(let value):
                        lines.append(
                            "  · " + (value.name.isEmpty ? say("Total") : value.name) + ": " + say.money(value.money))
                    case .record(let item):
                        lines.append(
                            "  · " + day(item.date) + " " + (item.counterparty ?? "") + ": " + say.money(item.amount))
                    }
                }
            }
            return lines.joined(separator: "\n")
        }
    }
#endif
