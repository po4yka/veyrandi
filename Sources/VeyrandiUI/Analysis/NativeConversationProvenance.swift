import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum NativeAnalysisProvenanceText {
    static func line(records: Int, provider: NativeAIProvider?, say: Localizer) -> String {
        let route = provider?.name ?? say("On this device")
        return say("Checked against \(records) records · \(route)")
    }
}

enum NativeAskAISuggestionText {
    static func sent(_ suggestion: NativeAskAISuggestion, say: Localizer) -> String {
        question(suggestion, hidden: true, say: say)
    }

    static func question(_ suggestion: NativeAskAISuggestion, hidden: Bool, say: Localizer, spoken: Bool = false)
        -> String
    {
        func figure(_ amount: Money, _ estimated: Bool) -> String {
            let text = NativeAnalysisMoneyText(amount, estimated: estimated, hidden: hidden, locale: say.locale)
            return spoken ? text.spoken : text.shown
        }
        return switch suggestion {
        case .spending:
            say("What did I spend in this period?")
        case .rose(let category, let amount, let estimated):
            if hidden {
                say("Why did \(category) rise?")
            } else {
                say("Why did \(category) rise by \(figure(amount, estimated))?")
            }
        case .fell(let category, let amount, let estimated):
            if hidden {
                say("Why did \(category) fall?")
            } else {
                say("Why did \(category) fall by \(figure(amount, estimated))?")
            }
        case .largest(let category, let amount, let estimated):
            if hidden {
                say("Why is \(category) my largest category?")
            } else {
                say("Why is \(category) my largest category (\(figure(amount, estimated)))?")
            }
        case .subscriptions(let amount):
            if hidden {
                say("What do my subscriptions cost in the next 30 days?")
            } else {
                say("What do my subscriptions cost in the next 30 days (\(figure(amount, false)))?")
            }
        }
    }

    static func emphasis(_ suggestion: NativeAskAISuggestion, hidden: Bool, say: Localizer) -> [String] {
        func figure(_ amount: Money, _ estimated: Bool) -> [String] {
            hidden
                ? [] : [NativeAnalysisMoneyText(amount, estimated: estimated, hidden: hidden, locale: say.locale).shown]
        }
        return switch suggestion {
        case .spending: []
        case .rose(let category, let amount, let estimated), .fell(let category, let amount, let estimated),
            .largest(let category, let amount, let estimated):
            [category] + figure(amount, estimated)
        case .subscriptions(let amount): figure(amount, false)
        }
    }
}

#if os(iOS)
    import SwiftUI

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
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("native.analysis.turn.provenance.\(runID.rawValue.uuidString)")
            .onAppear(perform: draw)
        }

        private func draw() {
            let first = session?.markProvenanceDrawn(runID) ?? false
            if first && !reduceMotion {
                withAnimation(Motion.fade) { drawn = true }
            } else {
                drawn = true
            }
        }
    }

    struct NativeConversationDetailsDisclosure: View {
        let details: NativeConversationDetails
        let identifier: String
        @Environment(\.locale) private var locale

        var body: some View {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 6) {
                    row("Period", range(details.period))
                    if let previous = details.previous { row("Compared with", range(previous)) }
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
                        warningText(warning).foregroundStyle(Lumen.warning)
                    }
                    row("Model", model)
                }
                .font(Font.allo(.footnote))
                .padding(.top, 4)
            } label: {
                Text.shell("Details").font(Font.allo(.footnote))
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
                Text(verbatim: value).foregroundStyle(Lumen.secondaryInk)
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
            NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year().shown(in: locale)) ?? ""
        }

        private func range(_ value: FinancialDateRange) -> String { day(value.start) + " – " + day(value.end) }
    }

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
                if record.prepared.request.spending.period.isCard {
                    NativeCardScopeLabel(
                        period: record.prepared.request.spending.period, current: detail.details.period,
                        previous: detail.details.previous, accounts: record.prepared.request.selectedUnits.count)
                } else {
                    LabeledContent {
                        Text(
                            verbatim: detail.accounts.map {
                                NativeAnalysisAccountPresentation.name($0, hidden: hidden, locale: locale)
                            }.joined(separator: ", ")
                        ).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Accounts")
                    }
                }
                LabeledContent {
                    Text.shell("Turn \(detail.turn) of \(detail.turns)").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Conversation")
                }
                delivery(detail, say: say)
            } header: {
                Text.shell("Run")
            }
            .accessibilityIdentifier("native.analysis.history.inspection")
        }

        @ViewBuilder private func delivery(_ detail: NativeAnalysisRunInspection, say: Localizer) -> some View {
            if record.answer == nil {
                LabeledContent {
                    Text(
                        verbatim: NativeFinancialDay.display(detail.details.cutoff)?.formatted(
                            .dateTime.day().month().year().shown(in: locale)) ?? ""
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Data as of")
                }
            }
            LabeledContent {
                Text(
                    verbatim: detail.recipients.first.map { $0.name + " · " + detail.details.modelID }
                        ?? say("Apple on-device model")
                ).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Model")
            }
            LabeledContent {
                Text(verbatim: detail.recipients.first?.recipientName ?? say("Nothing left this device"))
                    .foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Sent to")
            }
            LabeledContent {
                switch detail.payer {
                case .nobody: Text.shell("No charge")
                case .yourAccount(.chatGPTPlan): Text.shell("Your ChatGPT plan")
                case .yourAccount(let provider): Text.shell("Your \(provider.name) account")
                }
            } label: {
                Text.shell("Paid by")
            }
        }
    }
#endif
