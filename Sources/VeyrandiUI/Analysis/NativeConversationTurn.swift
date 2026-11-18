#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One turn of the conversation: the question, then the checked answer or the failure of that run.
    /// The scope that the Ask AI page would ask with now. An answer of another scope is stale.
    struct AskAITurnScope: Hashable {
        let units: Set<EntityID<AccountUnit>>
        let period: NativeSpendingRequest.Period
        let domains: Set<NativeConversationDomain>
    }

    struct NativeConversationTurn: View {
        let record: NativeAnalysisRecord
        var openEvidence: ((NativeConversationEvidenceItem) -> Void)?
        var openPreview: (() -> Void)?
        /// Nil outside the Ask AI page: only a records change makes the answer stale there.
        var scope: AskAITurnScope?
        /// Starts a new request with the question of this run, with a new review on a cloud route.
        var askAgain: (() -> Void)?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var runID: String { record.prepared.request.run.id.rawValue.uuidString }

        var body: some View {
            NativeConversationQuestionText(question: record.prepared.request.conversation.question)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .accessibilityIdentifier("native.analysis.turn.question.\(runID)")
            if let answer = record.answer {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(answer.sentences.enumerated()), id: \.offset) { index, sentence in
                        NativeConversationSentenceView(
                            sentence: sentence, identifier: "native.analysis.turn.sentence.\(runID).\(index)",
                            accountNames: record.prepared.facts.map(\.accountName),
                            openEvidence: openEvidence)
                    }
                    stale
                    if case .checked(let records) = record.provenance {
                        NativeAnalysisProvenanceFooter(record: record, records: records)
                    }
                    NativeConversationDetailsDisclosure(
                        details: record.prepared.details, identifier: "native.analysis.turn.details.\(runID)")
                    if !answer.changes.isEmpty, let openPreview {
                        Button(action: openPreview) {
                            Text.shell("Review \(answer.changes.count) changes")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.analysis.turn.review.\(runID)")
                    }
                    if record.prepared.model.provider != nil { NativeAIRunUsage(record: record) }
                }
            } else if record.state != .validated {
                VStack(alignment: .leading, spacing: 6) {
                    Text.shell(LocalizedStringKey(record.statusKey))
                        .accessibilityIdentifier("native.analysis.status")
                    if let failure = record.failure { NativeAnalysisCloudFailureText(failure: failure) }
                    // A reply that arrived and is hidden still states what the provider reported for it.
                    if let usage = record.withheldUsage { NativeAIUsageText(usage: usage) }
                    if record.mayStillCharge {
                        Text.shell("The provider may still charge for work already done.")
                            .font(.footnote).accessibilityIdentifier("native.analysis.mayCharge")
                    }
                    if record.chargeUnknown, record.prepared.model.provider == .openRouter {
                        Text.shell(
                            """
                            Settings > AI analysis > OpenRouter shows an approximate charge from the key's \
                            usage.
                            """
                        )
                        .font(.footnote).accessibilityIdentifier("native.analysis.mayCharge.approximate")
                    }
                }
            }
        }
    }

    extension NativeConversationTurn {
        private var staleness: NativeAnalysisStaleness {
            let basis = ledger.financialRead?.basis
            guard let scope else { return record.prepared.staleness(basis: basis) }
            return record.prepared.staleness(
                basis: basis, units: scope.units, period: scope.period, domains: scope.domains)
        }

        /// The answer keeps its values; Ask again sends the same question over the current records and scope.
        @ViewBuilder fileprivate var stale: some View {
            let state = staleness
            if state != .current {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell(
                        state == .earlierScope
                            ? "This answer used an earlier scope."
                            : "Records changed after this answer. It keeps its original values."
                    )
                    .font(.footnote).foregroundStyle(.secondary)
                    if let askAgain {
                        Button(action: askAgain) { Text.shell("Ask again") }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.analysis.turn.askAgain.\(runID)")
                    }
                }
                .accessibilityIdentifier("native.analysis.turn.stale.\(runID)")
            }
        }
    }

    /// A typed question can hold an amount or an account name, so hidden mode shows neither.
    struct NativeConversationQuestionText: View {
        let question: String
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            if hidden { Text.shell("Question hidden") } else { Text(verbatim: question) }
        }
    }

    /// Writes the amounts from `Money`, never from model text, so hidden mode masks them like any amount.
    struct NativeConversationSentenceView: View {
        let sentence: NativeConversationSentence
        let identifier: String
        /// The names that hidden mode masks, also where the model repeats one in its prose.
        var accountNames: [String] = []
        var openEvidence: ((NativeConversationEvidenceItem) -> Void)?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        /// The chips that fit under a sentence; the sheet of any chip shows the rest.
        private static let inlineLimit = 3

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(attributed).accessibilityLabel(Text(verbatim: spoken))
                    .accessibilityIdentifier(identifier)
                if !sentence.evidence.isEmpty, let openEvidence {
                    ViewThatFits(in: .horizontal) {
                        chips(openEvidence).fixedSize(horizontal: true, vertical: false)
                        ScrollView(.horizontal, showsIndicators: false) { chips(openEvidence) }
                    }
                }
            }
        }

        private func chips(_ open: @escaping (NativeConversationEvidenceItem) -> Void) -> some View {
            HStack(spacing: 6) {
                ForEach(Array(sentence.evidence.prefix(Self.inlineLimit).enumerated()), id: \.offset) { index, item in
                    Button {
                        open(.init(evidence: sentence.evidence, focus: index))
                    } label: {
                        NativeConversationEvidenceLabel(evidence: item, number: index + 1)
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("\(identifier).evidence.\(index)")
                }
                if sentence.evidence.count > Self.inlineLimit {
                    Button {
                        open(.init(evidence: sentence.evidence, focus: nil))
                    } label: {
                        Text.shell("Show all")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("\(identifier).evidence.all")
                }
            }
        }

        private var attributed: AttributedString {
            sentence.parts.reduce(into: AttributedString()) { result, part in
                switch part {
                case .text(let text): result += AttributedString(masked(text))
                case .amount(let money):
                    result +=
                        hidden
                        ? HeroFigure.parts(for: .hidden(money.currency), locale: locale)
                        : AttributedString(Localizer(locale: locale).money(money))
                }
            }
        }

        private func masked(_ text: String) -> String {
            guard hidden else { return text }
            let mask = NativeAnalysisAccountPresentation.name("", hidden: true, locale: locale)
            return accountNames.filter { !$0.isEmpty }.reduce(text) {
                $0.replacingOccurrences(of: $1, with: mask, options: .caseInsensitive)
            }
        }

        /// A screen reader never reads the four dots of a hidden amount.
        private var spoken: String {
            sentence.parts.map { part in
                switch part {
                case .text(let text): masked(text)
                case .amount(let money):
                    if hidden {
                        String(
                            localized: "Amounts are hidden", bundle: VeyrandiTypography.localizationBundle,
                            locale: locale)
                    } else {
                        Localizer(locale: locale).money(money)
                    }
                }
            }.joined()
        }
    }
#endif
