import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacAnalysisHistory: View {
    let session: NativeAnalysisSession
    let basis: CalculationReadBasis
    @State private var opened: NativeAnalysisRecord?
    @State private var busy = false
    @State private var failed = false

    var body: some View {
        List {
            if failed || session.failure == .historyUnavailable {
                Text("Analysis history could not be opened.")
            }
            if let opened {
                Button("Back to history", systemImage: "chevron.backward") { self.opened = nil }
                MacAnalysisAnswer(record: opened, basis: basis)
            } else {
                if session.history.isEmpty { Text("No questions yet") }
                ForEach(session.history, id: \.prepared.request.run.id) { record in
                    let id = record.prepared.request.run.id
                    HStack {
                        Button {
                            update {
                                guard case .saved(let current, _) = await session.historyRecord(runID: id) else {
                                    return false
                                }
                                opened = current
                                return true
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(verbatim: record.prepared.request.conversation.question).lineLimit(2)
                                Text(record.prepared.capturedAt, format: .dateTime.day().month().year().hour().minute())
                                    .font(Font.allo(.footnote)).foregroundStyle(.secondary)
                            }
                        }.buttonStyle(.plain)
                        Spacer()
                        Button("Move to Trash", systemImage: "trash", role: .destructive) {
                            update { await session.trash(runID: id) }
                        }.labelStyle(.iconOnly).buttonStyle(.borderless)
                    }
                }
                trash
            }
        }
        .disabled(busy)
        .task { await session.loadTrash() }
    }

    @ViewBuilder private var trash: some View {
        if !session.trashed.isEmpty {
            Section("Recently deleted") {
                ForEach(session.trashed, id: \.record.prepared.request.run.id) { item in
                    HStack {
                        Text(verbatim: item.record.prepared.request.conversation.question).lineLimit(2)
                        Spacer()
                        Button("Restore") {
                            update { await session.restore(runID: item.record.prepared.request.run.id) }
                        }
                    }
                }
            }
        }
    }

    private func update(_ action: @escaping @MainActor () async -> Bool) {
        guard !busy else { return }
        busy = true
        Task {
            failed = await !action()
            busy = false
        }
    }
}

struct MacAnalysisAnswer: View {
    let record: NativeAnalysisRecord
    let basis: CalculationReadBasis
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: record.prepared.request.conversation.question)
                .font(Font.allo(.body, weight: .medium)).frame(maxWidth: .infinity, alignment: .trailing)
            if record.prepared.staleness(basis: basis) != .current {
                Label("Records have changed since this answer.", systemImage: "clock.arrow.circlepath")
            }
            if let answer = record.answer {
                ForEach(Array(answer.sentences.enumerated()), id: \.offset) { _, sentence in
                    Text(formatted(sentence)).textSelection(.enabled)
                    if !sentence.evidence.isEmpty { evidence(sentence) }
                }
                if !answer.changes.isEmpty {
                    Text("No changes have been applied to the book.").foregroundStyle(.secondary)
                }
            } else {
                Text(MacAnalysisOptions.message(record.failure ?? .unknownOutcome))
            }
            DisclosureGroup("Data used") {
                let details = record.prepared.details
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        MacFinancialDateText(day: details.period.start)
                        Text(verbatim: "–")
                        MacFinancialDateText(day: details.period.end)
                    }
                    ForEach(record.prepared.facts, id: \.unit.id) { fact in
                        Text(verbatim: fact.accountName + " · " + fact.unit.currency.code)
                    }
                    Text("Records checked: \(details.recordsRead)")
                    Text(verbatim: details.modelID)
                    Text(details.capturedAt, format: .dateTime.day().month().year().hour().minute())
                }.frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.secondary)
            }
        }.padding(.vertical, 8)
    }

    private func evidence(_ sentence: NativeConversationSentence) -> some View {
        DisclosureGroup("Sources") {
            ForEach(Array(sentence.evidence.enumerated()), id: \.offset) { _, item in
                HStack {
                    switch item {
                    case .value(let value):
                        Text(verbatim: value.name)
                        Spacer()
                        LumenMoneyText(money: value.money, size: .row)
                    case .record(let source):
                        MacFinancialDateText(day: source.date)
                        if let name = source.counterparty { Text(verbatim: name) }
                        Spacer()
                        LumenMoneyText(money: source.amount, size: .row)
                    }
                }
            }
        }
    }

    private func formatted(_ sentence: NativeConversationSentence) -> AttributedString {
        sentence.parts.reduce(into: AttributedString()) { result, part in
            switch part {
            case .text(let text): result += AttributedString(text)
            case .amount(let value, let estimated):
                if estimated { result += AttributedString("≈\u{00A0}") }
                result += LumenFigureParts.parts(
                    value, currency: value.currency, hidden: false, signed: false, locale: locale)
            case .workHours(let work):
                if work.converted || work.rounded { result += AttributedString("≈\u{00A0}") }
                let hours = work.hours.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
                result += AttributedString(String(localized: LocalizedStringResource("\(hours) h", locale: locale)))
            }
        }
    }
}
