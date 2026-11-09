#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The sources behind one sentence, for the Evidence sheet.
    struct NativeConversationEvidenceItem: Identifiable {
        let id = UUID()
        let evidence: [NativeConversationSentence.Evidence]
        /// The chip that opened the sheet; nil opens the full list.
        let focus: Int?
        var shown: [NativeConversationSentence.Evidence] { focus.map { [evidence[$0]] } ?? evidence }
    }

    struct NativeConversationEvidenceLabel: View {
        let evidence: NativeConversationSentence.Evidence
        let number: Int
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(spacing: 4) {
                Text(verbatim: String(number)).monospacedDigit().foregroundStyle(.secondary)
                name
            }
            .lineLimit(1).font(.footnote)
        }

        @ViewBuilder private var name: some View {
            switch evidence {
            case .value(let value):
                if value.kind == .balance {
                    Text(verbatim: NativeAnalysisAccountPresentation.name(value.name, hidden: hidden, locale: locale))
                } else if value.name.isEmpty {
                    Text.shell("Total spending")
                } else {
                    Text(verbatim: value.name)
                }
            case .record(let record):
                if let counterparty = record.counterparty {
                    Text(verbatim: counterparty)
                } else if let date = NativeFinancialDay.display(record.date) {
                    Text(date, format: .dateTime.month().day())
                }
            }
        }
    }

    /// What supports a sentence: each value with its amount, and the records that open their own pages.
    struct NativeConversationEvidenceSheet: View {
        let item: NativeConversationEvidenceItem
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationStack {
                List {
                    ForEach(Array(item.shown.enumerated()), id: \.offset) { _, evidence in
                        switch evidence {
                        case .value(let value): valueSection(value)
                        case .record(let record): Section { recordRow(record.event) }
                        }
                    }
                }
                .navigationTitle(Text.shell("Evidence"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.analysis.evidence.done")
                    }
                }
            }
            .accessibilityIdentifier("native.analysis.evidence")
        }

        private func valueSection(_ value: NativeConversationValue) -> some View {
            Section {
                LabeledContent {
                    amount(value.money)
                } label: {
                    NativeConversationEvidenceLabel(evidence: .value(value), number: 1).labelsHidden()
                }
                ForEach(value.records, id: \.id) { recordRow($0) }
            } header: {
                Text.shell(LocalizedStringKey(value.kind.titleKey))
            }
        }

        @ViewBuilder private func amount(_ money: Money) -> some View {
            if hidden {
                Text(HeroFigure.parts(for: .hidden(money.currency), locale: locale))
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
            } else {
                Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
            }
        }

        /// A record removed after the answer stays out of the list; the answer keeps its original value.
        @ViewBuilder private func recordRow(_ reference: ScopedReference<LedgerEvent>) -> some View {
            if let event = ledger.book?.events.first(where: { $0.id == reference.id && $0.metadata.state.isActive }) {
                Button {
                    dismiss()
                    shell.open(
                        .transactionEvent(
                            root: shell.selection, spaceID: event.metadata.spaceID.rawValue,
                            eventID: event.id.rawValue))
                } label: {
                    NativeTransactionRow(event: event).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.analysis.evidence.record.\(event.id.rawValue.uuidString)")
            } else {
                Text.shell("Some records changed after this request.").font(.footnote)
            }
        }
    }

    extension NativeConversationValueKind {
        var titleKey: String {
            switch self {
            case .balance: "Balance"
            case .spendingCurrent, .totalCurrent: "Spending in this period"
            case .spendingPrevious, .totalPrevious: "Spending in the previous period"
            case .spendingChange: "Change in spending"
            case .budgetLimit: "Budget limit"
            case .budgetSpent: "Spent of the budget"
            case .subscriptionCharge: "Next subscription charge"
            case .plannedPayment: "Next planned payment"
            }
        }
    }
#endif
