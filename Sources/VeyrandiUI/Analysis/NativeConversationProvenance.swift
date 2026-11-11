import Foundation
import VeyrandiApplication
import VeyrandiCore

/// The provenance line of a checked answer: the records it was checked against and the route that answered.
enum NativeAnalysisProvenanceText {
    static func line(records: Int, provider: NativeAIProvider?, say: Localizer) -> String {
        let route = provider?.name ?? say("On this device")
        return say("Checked against \(records) records · \(route)")
    }
}

/// The plain sentence of a suggested question. Hidden mode keeps the words and drops the figure.
enum NativeAskAISuggestionText {
    /// The question that is sent and kept in the run history. It has no figure, so hidden mode, Ask again and an
    /// export never show an amount from it.
    static func sent(_ suggestion: NativeAskAISuggestion, say: Localizer) -> String {
        question(suggestion, hidden: true, say: say)
    }

    static func question(_ suggestion: NativeAskAISuggestion, hidden: Bool, say: Localizer) -> String {
        switch suggestion {
        case .spending:
            say("What did I spend in this period?")
        case .rose(let category, let amount):
            if hidden {
                say("Why did \(category) rise?")
            } else {
                say("Why did \(category) rise by \(say.money(amount))?")
            }
        case .fell(let category, let amount):
            if hidden {
                say("Why did \(category) fall?")
            } else {
                say("Why did \(category) fall by \(say.money(amount))?")
            }
        case .largest(let category, let amount):
            if hidden {
                say("Why is \(category) my largest category?")
            } else {
                say("Why is \(category) my largest category (\(say.money(amount)))?")
            }
        case .subscriptions(let amount):
            if hidden {
                say("What do my subscriptions cost in the next 30 days?")
            } else {
                say("What do my subscriptions cost in the next 30 days (\(say.money(amount)))?")
            }
        }
    }

    /// The category and the figure of the sentence, which the row emphasizes.
    static func emphasis(_ suggestion: NativeAskAISuggestion, hidden: Bool, say: Localizer) -> [String] {
        let figure: (Money) -> [String] = { hidden ? [] : [say.money($0)] }
        return switch suggestion {
        case .spending: []
        case .rose(let category, let amount), .fell(let category, let amount),
            .largest(let category, let amount):
            [category] + figure(amount)
        case .subscriptions(let amount): figure(amount)
        }
    }
}

#if os(iOS)
    import SwiftUI

    /// "Checked against N records · route". Its checkmark draws once, when the answer first appears.
    struct NativeAnalysisProvenanceFooter: View {
        let record: NativeAnalysisRecord
        let records: Int
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.locale) private var locale
        @State private var drawn = false

        private var runID: EntityID<AnalysisRun> { record.prepared.request.run.id }

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                ZStack {
                    if drawn { Image(systemName: "checkmark").transition(.symbolEffect(.drawOn)) }
                }
                .frame(minWidth: 14)
                .accessibilityHidden(true)
                Text(
                    verbatim: NativeAnalysisProvenanceText.line(
                        records: records, provider: record.prepared.model.provider, say: Localizer(locale: locale)))
            }
            .font(.footnote).foregroundStyle(.secondary)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("native.analysis.turn.provenance.\(runID.rawValue.uuidString)")
            .onAppear(perform: draw)
        }

        /// A later render of the same answer and Reduce Motion show the checkmark at once.
        private func draw() {
            let first = session?.markProvenanceDrawn(runID) ?? false
            if first && !reduceMotion {
                withAnimation(Motion.fade) { drawn = true }
            } else {
                drawn = true
            }
        }
    }

    /// Details of an answer: the periods, the cutoff, the coverage, the assumptions, the warnings and the model.
    struct NativeConversationDetailsDisclosure: View {
        let details: NativeConversationDetails
        let identifier: String
        @Environment(\.locale) private var locale

        var body: some View {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 6) {
                    row("Period", range(details.period))
                    row("Compared with", range(details.previous))
                    row("Data as of", day(details.cutoff))
                    row("Records read", details.recordsRead.formatted(.number.locale(locale)))
                    ForEach(NativeConversationDomain.allCases, id: \.self) { domain in
                        if let count = details.domains[domain] {
                            row(domain.titleKey, count.formatted(.number.locale(locale)))
                        }
                    }
                    Text.shell(
                        details.converted
                            ? "Amounts in \(details.currency.code), converted at the rates in Settings."
                            : "Amounts in \(details.currency.code).")
                    ForEach(details.warnings, id: \.self) { warning in
                        warningText(warning).foregroundStyle(.orange)
                    }
                    row("Model", model)
                }
                .font(.footnote)
                .padding(.top, 4)
            } label: {
                Text.shell("Details").font(.footnote)
            }
            .accessibilityIdentifier(identifier)
        }

        private var model: String {
            guard let provider = details.provider else {
                return Localizer(locale: locale)("Apple on-device model")
            }
            return provider.name + " · " + details.modelID
        }

        private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
            LabeledContent {
                Text(verbatim: value)
            } label: {
                Text.shell(title)
            }
        }

        @ViewBuilder private func warningText(_ warning: NativeConversationDetails.Warning) -> some View {
            switch warning {
            case .approximate: Text.shell("Some values are missing or rounded, so totals are approximate.")
            case .noRecords: Text.shell("No spending records in this period.")
            case .categoriesLeftOut(let count): Text.shell("\(count) smaller categories were not sent.")
            }
        }

        private func day(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year().locale(locale)) ?? ""
        }

        private func range(_ value: FinancialDateRange) -> String { day(value.start) + " – " + day(value.end) }
    }

    /// The immutable facts of a run on its detail page.
    struct NativeAnalysisRunInspectionSection: View {
        let record: NativeAnalysisRecord
        let thread: [NativeAnalysisRecord]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let detail = record.inspection(thread: thread)
            let say = Localizer(locale: locale)
            Section {
                LabeledContent {
                    NativeConversationQuestionText(question: detail.question)
                } label: {
                    Text.shell("Question")
                }
                LabeledContent {
                    Text(
                        verbatim: detail.accounts.map {
                            NativeAnalysisAccountPresentation.name($0, hidden: hidden, locale: locale)
                        }.joined(separator: ", "))
                } label: {
                    Text.shell("Accounts")
                }
                LabeledContent {
                    Text.shell("Turn \(detail.turn) of \(detail.turns)")
                } label: {
                    Text.shell("Conversation")
                }
                delivery(detail, say: say)
            } header: {
                Text.shell("Run")
            }
            .accessibilityIdentifier("native.analysis.history.inspection")
        }

        /// The data date of a run without an answer, the model, the recipient and the payer.
        @ViewBuilder private func delivery(_ detail: NativeAnalysisRunInspection, say: Localizer) -> some View {
            if record.answer == nil {
                LabeledContent {
                    Text(
                        verbatim: NativeFinancialDay.display(detail.details.cutoff)?.formatted(
                            .dateTime.day().month().year().locale(locale)) ?? "")
                } label: {
                    Text.shell("Data as of")
                }
            }
            LabeledContent {
                Text(
                    verbatim: detail.recipients.first.map { $0.name + " · " + detail.details.modelID }
                        ?? say("Apple on-device model"))
            } label: {
                Text.shell("Model")
            }
            LabeledContent {
                Text(verbatim: detail.recipients.first?.name ?? say("Nothing left this device"))
            } label: {
                Text.shell("Sent to")
            }
            LabeledContent {
                switch detail.payer {
                case .nobody: Text.shell("No charge")
                case .yourAccount(let provider): Text.shell("Your \(provider.name) account")
                }
            } label: {
                Text.shell("Paid by")
            }
        }
    }
#endif
