import Foundation
import VeyrandiCore
import VeyrandiPresentation

struct NativeAnalysisMoneyText {
    let shown: String
    let spoken: String

    init(_ money: Money, estimated: Bool, hidden: Bool, locale: Locale) {
        let say = Localizer(locale: locale)
        if hidden {
            shown = say("Amounts are hidden")
            spoken = shown
        } else {
            shown = (estimated ? "≈\u{00A0}" : "") + say.money(money)
            spoken = say.spokenMoney(money, estimated: estimated)
        }
    }
}

#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeConversationEvidenceItem: Identifiable {
        let id = UUID()
        let evidence: [NativeConversationSentence.Evidence]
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
                Text(verbatim: String(number)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                name
            }
            .lineLimit(1).font(Font.allo(.footnote))
        }

        @ViewBuilder private var name: some View {
            switch evidence {
            case .value(let value):
                if value.kind == .balance {
                    Text(verbatim: NativeAnalysisAccountPresentation.name(value.name, hidden: hidden, locale: locale))
                } else if value.kind == .workCost {
                    Text.shell("Work equivalent")
                } else if value.kind == .totalChange {
                    Text.shell("Change in spending")
                } else if value.kind == .subscriptionYear {
                    Text.shell("Subscriptions a year")
                } else if value.name.isEmpty {
                    Text.shell(value.kind.isCategory ? "No category" : "Spent")
                } else {
                    Text(verbatim: NativeNameMask.name(value.name, hidden: hidden))
                }
            case .record(let record):
                if let counterparty = record.counterparty {
                    Text(verbatim: NativeNameMask.name(counterparty, hidden: hidden))
                } else if let date = NativeFinancialDay.display(record.date) {
                    Text(date, format: .dateTime.month().day())
                }
            }
        }
    }

    struct NativeConversationEvidenceSheet: View {
        let item: NativeConversationEvidenceItem
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationStack {
                LumenList {
                    ForEach(Array(item.shown.enumerated()), id: \.offset) { _, evidence in
                        switch evidence {
                        case .value(let value): valueSection(value)
                        case .record(let record): Section { recordRow(record.event) }
                        }
                    }
                }
                .lumenSheetTitle("Evidence")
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
                if let work = value.work {
                    NativeAnalysisWorkDetails(work: work)
                } else {
                    LabeledContent {
                        amount(value)
                    } label: {
                        NativeConversationEvidenceLabel(evidence: .value(value), number: 1).labelsHidden()
                    }
                }
                ForEach(value.records, id: \.id) { recordRow($0) }
            } header: {
                Text.shell(LocalizedStringKey(value.kind.titleKey))
            }
        }

        @ViewBuilder private func amount(_ value: NativeConversationValue) -> some View {
            if hidden {
                Text(HeroFigure.parts(for: .hidden(value.money.currency), locale: locale))
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
            } else {
                let text = NativeAnalysisMoneyText(
                    value.money, estimated: value.estimated, hidden: false, locale: locale)
                Text(verbatim: text.shown).monospacedDigit().accessibilityLabel(Text(verbatim: text.spoken))
            }
        }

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
                Text.shell("Some records changed after this request.").font(Font.allo(.footnote))
            }
        }
    }

    struct NativeAnalysisWorkDetails: View {
        let work: NativeWorkAnalysis
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            LabeledContent {
                let say = Localizer(locale: locale)
                Text(verbatim: hidden ? say("Amounts are hidden") : say.money(work.cost))
            } label: {
                Text.shell("Cost")
            }
            LabeledContent {
                Text(verbatim: work.hoursText(hidden: hidden, locale: locale))
            } label: {
                Text.shell("Work hours")
            }
        }
    }

    extension NativeWorkAnalysis {
        func hoursText(hidden: Bool, locale: Locale) -> String {
            let say = Localizer(locale: locale)
            guard !hidden else { return say("Amounts are hidden") }
            let number = hours.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
            let shown = (rounded || converted ? "≈\u{00A0}" : "") + number
            return say("\(shown) h")
        }
    }

    struct NativeAnalysisCardValues: View {
        let prepared: NativeAnalysisPrepared
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            DisclosureGroup {
                ForEach(prepared.conversationValues) { value in
                    LabeledContent {
                        let text = NativeAnalysisMoneyText(
                            value.money, estimated: value.estimated, hidden: hidden, locale: locale)
                        Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                    } label: {
                        VStack(alignment: .leading) {
                            if value.kind == .balance {
                                Text(
                                    verbatim: NativeAnalysisAccountPresentation.name(
                                        value.name, hidden: hidden, locale: locale))
                            } else if !value.name.isEmpty {
                                Text(verbatim: NativeNameMask.name(value.name, hidden: hidden))
                            } else if value.kind.isCategory {
                                Text.shell("No category")
                            }
                            Text.shell(LocalizedStringKey(value.kind.titleKey))
                        }
                    }
                }
            } label: {
                Text.shell(prepared.spending.forecast == nil ? "Spent" : "By month")
            }
            .accessibilityIdentifier("native.analysis.review.cardValues")
        }
    }

    extension NativeConversationValueKind {
        var isCategory: Bool {
            self == .spendingCurrent || self == .spendingPrevious || self == .spendingChange
        }

        var titleKey: String {
            switch self {
            case .balance: "Balance"
            case .spendingCurrent, .totalCurrent: "Spent in this period"
            case .spendingPrevious, .totalPrevious: "Spent in the previous period"
            case .spendingChange, .totalChange: "Change in spending"
            case .workCost: "Work equivalent"
            case .budgetLimit: "Budget limit"
            case .budgetSpent: "Spent of the budget"
            case .subscriptionYear: "Next 12 months"
            case .subscriptionMonth: "By month"
            case .subscriptionCharge: "Next subscription charge"
            case .plannedPayment: "Next planned payment"
            }
        }
    }
#endif
