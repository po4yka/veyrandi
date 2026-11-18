#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The questions that an empty conversation offers, computed from the scope. A tap sends the question without
    /// its figure.
    struct AskAISuggestionsSection: View {
        let units: Set<EntityID<AccountUnit>>
        let period: NativeSpendingRequest.Period?
        let enabled: Bool
        let choose: (NativeAskAISuggestion, String) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        private var suggestions: [NativeAskAISuggestion] {
            guard let read = ledger.financialRead, let cutoff = NativeAnalysisConsent.day(referenceDate ?? Date()),
                let period,
                !units.isEmpty
            else { return [] }
            let preferences = currencySession?.value
            return NativeAskAISuggestions.compute(
                read: read, units: units, cutoff: cutoff,
                spending: .init(
                    period: period, currency: preferences?.reportingCurrency, rates: preferences?.activeRates ?? []))
        }

        var body: some View {
            let say = Localizer(locale: locale)
            Section {
                ForEach(Array(suggestions.enumerated()), id: \.offset) { index, suggestion in
                    Button {
                        choose(suggestion, NativeAskAISuggestionText.sent(suggestion, say: say))
                    } label: {
                        Text(text(suggestion, say: say))
                            .foregroundStyle(Color.primary)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .disabled(!enabled)
                    .accessibilityIdentifier("native.analysis.suggestion.\(index)")
                }
            }
        }

        /// The sentence of a suggestion with its category and figure in the emphasis of the summary sentence.
        private func text(_ suggestion: NativeAskAISuggestion, say: Localizer) -> AttributedString {
            var text = AttributedString(NativeAskAISuggestionText.question(suggestion, hidden: hidden, say: say))
            for part in NativeAskAISuggestionText.emphasis(suggestion, hidden: hidden, say: say) {
                if let range = text.range(of: part) { text[range].font = .body.weight(.semibold) }
            }
            return text
        }
    }
#endif
