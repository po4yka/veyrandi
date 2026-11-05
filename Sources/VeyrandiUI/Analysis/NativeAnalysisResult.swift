#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalysisFactRow: View {
        let fact: NativeAnalysisFact
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: NativeAnalysisAccountPresentation.name(fact.accountName, hidden: hidden, locale: locale))
                Text(verbatim: fact.unit.currency.code).font(.caption).foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.currency")
                if hidden {
                    Text(HeroFigure.parts(for: .hidden(fact.unit.currency), locale: locale))
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    switch fact.balance {
                    case .anchored(let amount):
                        Text(verbatim: Localizer(locale: locale).money(amount)).monospacedDigit()
                    case .unknownBeforeOpening: Text.shell("Balance is unavailable before the opening date.")
                    case .unavailableOpening: Text.shell("An opening balance is missing.")
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeAnalysisDeliverySection: View {
        let delivery: NativeAnalysisDelivery
        var retry: (() -> Void)?
        var headerIdentifier: String?
        /// The attempt of the current request, and its action. History shows neither, because a closed run is final.
        var attempt = 1
        var recovery: NativeAnalysisRecovery?
        var recover: ((NativeAnalysisRecovery) -> Void)?
        var isBusy = false
        var body: some View {
            Section {
                switch delivery {
                case .withheld(_, let reason):
                    Text.shell(
                        reason == .unknownOutcome
                            ? "Interrupted. The original outcome is unknown."
                            : "Your access changed. This result is hidden.")
                case .saved(let record, let freshness):
                    result(record, freshness: freshness)
                    Text.shell(LocalizedStringKey(record.statusKey))
                        .accessibilityIdentifier("native.analysis.status")
                    if attempt > 1 {
                        Text.shell("Attempt \(attempt - 1) · Too many requests")
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("native.analysis.priorAttempt")
                    }
                    if let failure = record.failure { NativeAnalysisCloudFailureText(failure: failure) }
                    if record.mayStillCharge {
                        Text.shell("The provider may still charge for work already done.")
                            .accessibilityIdentifier("native.analysis.mayCharge")
                    }
                    if let recovery, let recover, let failure = record.failure {
                        if record.prepared.model.provider != nil, NativeAnalysisCloudFailureText.key(failure) == nil {
                            Text.shell("Veyrandi did not switch routes.").foregroundStyle(.secondary)
                        }
                        NativeAnalysisRecoveryButton(recovery: recovery, failure: failure, action: recover)
                            .disabled(isBusy)
                    }
                    if let usage = record.selection?.usage { NativeAIUsageText(usage: usage) }
                case .historyUnsaved(let record, let freshness):
                    result(record, freshness: freshness)
                    Text.shell(
                        record.state == .validated
                            ? "Summary completed. History is not saved." : "Analysis outcome is not saved to history.")
                    if let retry {
                        Button(action: retry) { Text.shell("Retry history save") }.buttonStyle(.actionCapsule)
                    }
                }
            } header: {
                Text.shell(isSpending ? "Spending" : "Account facts").foregroundStyle(Color.primary)
                    .accessibilityIdentifier(
                        headerIdentifier ?? (completed ? "native.analysis.completed" : "native.analysis.outcome"))
            }
        }
        private var isSpending: Bool {
            switch delivery {
            case .saved(let record, _), .historyUnsaved(let record, _): record.prepared.spending != nil
            case .withheld: false
            }
        }
        private var completed: Bool {
            switch delivery {
            case .saved(let record, _), .historyUnsaved(let record, _): record.state == .validated
            case .withheld: false
            }
        }
        @ViewBuilder
        private func result(_ record: NativeAnalysisRecord, freshness: NativeAnalysisFreshness) -> some View {
            if record.state == .validated, let selection = record.selection, let spending = record.prepared.spending {
                NativeSpendingExplanation(
                    spending: spending, selection: selection,
                    converted: Set(record.prepared.facts.map(\.unit.currency)) != [spending.currency])
                if case .changedSource = freshness {
                    Text.shell("Records changed after this request. This summary keeps its original facts.")
                }
            } else if record.state == .validated, let selection = record.selection {
                if let date = NativeFinancialDay.display(record.prepared.request.cutoff) {
                    LabeledContent {
                        Text(date, format: .dateTime.year().month().day())
                            .foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.analysis.balanceDate")
                    } label: {
                        Text.shell("Balance date")
                    }
                }
                ForEach(selection.blocks, id: \.section) { block in
                    ForEach(block.factIDs, id: \.self) { id in
                        if let fact = record.prepared.facts.first(where: { $0.id == id }) {
                            NativeAnalysisFactRow(fact: fact)
                        }
                    }
                }
                if selection.blocks.isEmpty { Text.shell("No facts match this question.") }
                if case .changedSource = freshness {
                    Text.shell("Records changed after this request. This summary keeps its original facts.")
                }
            }
        }
    }

    extension NativeAnalysisRecord {
        /// A stopped or declined cloud run may already have reached the provider.
        var mayStillCharge: Bool {
            prepared.model.provider != nil && (state == .cancelled || state == .refused)
        }

        var statusKey: String {
            if failure == .guardrail { return "Ask AI cannot do that" }
            return switch state {
            case .validated: "Saved in analysis history"
            case .refused: "Ask AI cannot do that"
            case .cancelled: "Canceled. Nothing changed."
            case .unknown, .generating: "Interrupted. The original outcome is unknown."
            default: "Analysis failed. No records changed."
            }
        }
    }
#endif
