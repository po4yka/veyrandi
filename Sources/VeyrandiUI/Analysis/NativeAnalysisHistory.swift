#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalysisRunsPage: View {
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList {
                if let session { NativeAnalysisHistorySection(session: session) }
            }
            .navigationTitle(Text.shell("Analysis runs"))
            .toolbarTitleDisplayMode(.inline)
            .task {
                guard let session, !session.isRunning else { return }
                let language = session.language ?? AppLanguage(matching: locale)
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
                            .font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                            .accessibilityIdentifier(
                                "native.analysis.history.capturedAt.\(record.prepared.request.run.id.rawValue)")
                        }
                    }
                    .accessibilityIdentifier("native.analysis.history.run.\(record.prepared.request.run.id.rawValue)")
                }
            }
            Section {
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
            LumenList {
                if let delivery {
                    NativeAnalysisDeliverySection(
                        delivery: delivery, headerIdentifier: "native.analysis.history.detail",
                        askAgain: record.map { record in { ask(record) } })
                    if let record {
                        NativeAnalysisRunInspectionSection(record: record, thread: session?.history ?? [record])
                        actions(record)
                    }
                } else {
                    LumenWaitRows()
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

        private func ask(_ record: NativeAnalysisRecord) {
            shell.askAbout(.init(restoring: record.prepared))
        }

        @ViewBuilder private func actions(_ record: NativeAnalysisRecord) -> some View {
            Section {
                if record.answer != nil {
                    Button {
                        exporting = true
                    } label: {
                        Text.shell("Export")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.analysis.history.export")
                }
                Button(role: .destructive) {
                    askDelete = true
                } label: {
                    Text.shell("Delete")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session?.isRunning == true)
                .accessibilityIdentifier("native.analysis.history.delete")
            }
        }
    }

    struct NativeAnalysisTrashPage: View {
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList {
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
                                let until = item.until.formatted(.dateTime.day().month().year().shown(in: locale))
                                Text.shell("Deleted for good after \(until)")
                                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native.analysis.trash.run.\(id.rawValue)")
                            Spacer()
                            Button {
                                Task { await session.restore(runID: id) }
                            } label: {
                                Text.shell("Restore")
                            }
                            .buttonStyle(.actionCapsule)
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

    struct NativeAnalysisExportSheet: View {
        let record: NativeAnalysisRecord
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        LabeledContent {
                            Text.shell("The app you choose").foregroundStyle(Lumen.secondaryInk)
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
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                        Text.shell("No key and no unchecked text.").font(Font.allo(.footnote)).foregroundStyle(
                            Lumen.secondaryInk)
                    }
                    if let text = NativeAnalysisExport.text(record, hidden: hidden, locale: locale) {
                        ShareLink(item: text) { Text.shell("Export") }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.analysis.export.share")
                    }
                }
                .lumenSheetTitle("Export this run")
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

    enum NativeAnalysisExport {
        private static func scope(_ prepared: NativeAnalysisPrepared, hidden: Bool, locale: Locale) -> [String] {
            let say = Localizer(locale: locale)
            let period = prepared.request.spending.period
            if let work = period.workComparison {
                return [say("Work equivalent"), work.pay == .gross ? say("Gross pay") : say("Net pay")]
            }
            if period.isForecast { return [say("Subscriptions a year")] }
            if period.isCard {
                var lines = [say("Accounts: \(prepared.request.selectedUnits.count)")]
                if case .weeks(_, false, _) = period { lines.append(say("Without imported history")) }
                return lines
            }
            let accounts = prepared.facts.map {
                NativeAnalysisAccountPresentation.name($0.accountName, hidden: hidden, locale: locale)
            }
            return [say.labeled(say("Accounts"), accounts.listed(in: locale))]
        }

        private static func categoryPeriod(_ kind: NativeConversationValueKind, say: Localizer) -> String {
            switch kind {
            case .spendingCurrent: say("Spent in this period")
            case .spendingPrevious: say("Spent in the previous period")
            default: say("Change in spending")
            }
        }

        private static func evidenceLines(_ value: NativeConversationValue, locale: Locale) -> [String] {
            let say = Localizer(locale: locale)
            let title: String =
                switch value.kind {
                case .workCost: say("Cost")
                case .totalCurrent: say("Spent in this period")
                case .totalPrevious: say("Spent in the previous period")
                case .totalChange: say("Change in spending")
                case .subscriptionYear: say("Subscriptions a year")
                default: value.name.isEmpty ? say("Total") : value.name
                }
            let name = value.name.isEmpty ? say("No category") : value.name
            let label = value.kind.isCategory ? name + " · " + categoryPeriod(value.kind, say: say) : title
            let text = NativeAnalysisMoneyText(value.money, estimated: value.estimated, hidden: false, locale: locale)
            var lines = ["  · " + say.labeled(label, text.shown)]
            if let work = value.work {
                let hours = work.hoursText(hidden: false, locale: locale)
                lines.append("  · " + say.labeled(say("Work hours"), hours))
            }
            return lines
        }

        static func text(_ record: NativeAnalysisRecord, hidden: Bool, locale: Locale) -> String? {
            guard let answer = record.answer else { return nil }
            let say = Localizer(locale: locale)
            let prepared = record.prepared
            let window = prepared.spending.window.current
            func day(_ value: FinancialDate) -> String {
                NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year().shown(in: locale)) ?? ""
            }
            var lines = [
                say("Veyrandi analysis run"),
                say.labeled(
                    say("Question"), hidden ? say("Question hidden") : prepared.request.conversation.question),
            ]
            lines.append(contentsOf: scope(prepared, hidden: hidden, locale: locale))
            lines.append(say.labeled(say("Period"), day(window.start) + " – " + day(window.end)))
            if prepared.request.spending.period.isCard, let previous = prepared.spending.window.previous {
                lines.append(say.labeled(say("Compared with"), day(previous.start) + " – " + day(previous.end)))
            }
            let provider = prepared.model.provider.map { $0.name + " · " } ?? ""
            lines.append(say.labeled(say("Model"), provider + prepared.model.modelID))
            lines.append("")
            guard !hidden else { return (lines + [say("Amounts are hidden")]).joined(separator: "\n") }
            for sentence in answer.sentences {
                lines.append(
                    sentence.parts.map {
                        switch $0 {
                        case .text(let text): text
                        case .amount(let money, let estimated):
                            NativeAnalysisMoneyText(money, estimated: estimated, hidden: false, locale: locale).shown
                        case .workHours(let work): work.hoursText(hidden: false, locale: locale)
                        }
                    }.joined())
                for evidence in sentence.evidence {
                    switch evidence {
                    case .value(let value):
                        lines.append(contentsOf: evidenceLines(value, locale: locale))
                    case .record(let item):
                        lines.append(
                            "  · "
                                + say.labeled(day(item.date) + " " + (item.counterparty ?? ""), say.money(item.amount)))
                    }
                }
            }
            return lines.joined(separator: "\n")
        }
    }
#endif
