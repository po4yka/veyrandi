#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentPriceReviewFacts: View {
        let quote: PriceObservation
        let selected: Bool
        let identifier: String
        let locale: Locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else {
                    Text(verbatim: Localizer(locale: locale).capitalAmount(quote.basis.unitPrice)).foregroundStyle(
                        Color.primary)
                }
            } label: {
                Text.shell("Unit price")
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier + ".amount")
            LabeledContent {
                Text(verbatim: quote.basis.unitPrice.currency.code).foregroundStyle(Color.primary)
            } label: {
                Text.shell("Price currency")
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier + ".currency")
            if let date = NativeFinancialDay.display(quote.basis.financialDate) {
                LabeledContent {
                    Text(date, style: .date).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Price date")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(identifier + ".date")
            }
            LabeledContent {
                origin
            } label: {
                Text.shell("Price source")
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier + ".origin")
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else {
                    Text.shell(selected ? "Selected for valuation" : "Not selected for valuation").foregroundStyle(
                        Color.primary)
                }
            } label: {
                Text.shell("Valuation selection")
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier + ".selection")
        }
        @ViewBuilder private var origin: some View {
            switch quote.basis.origin {
            case .manual: Text.shell("Manual price").foregroundStyle(Color.primary)
            case .provider(let identifier, let vintage):
                if hidden {
                    Text.shell("Provider price").foregroundStyle(Color.primary)
                } else {
                    VStack(alignment: .leading) {
                        Text(verbatim: identifier).foregroundStyle(Color.primary)
                        Text(verbatim: vintage).foregroundStyle(Color.primary)
                    }
                }
            }
        }
    }
    struct NativeInvestmentPriceComparison: View {
        let prepared: NativeInvestmentPricePrepared
        let locale: Locale
        var body: some View {
            if let original = prepared.originalQuote {
                Section {
                    NativeInvestmentPriceReviewFacts(
                        quote: original, selected: prepared.original.selectedQuote?.id == original.id,
                        identifier: "native.investment.price.review.original", locale: locale)
                } header: {
                    Text.shell("Original price").foregroundStyle(Color.primary)
                }
            } else {
                Text.shell("No original quote").foregroundStyle(Color.primary)
            }
            if let selected = prepared.originalSelectedQuote, selected.id != prepared.originalQuote?.id {
                Section {
                    NativeInvestmentPriceReviewFacts(
                        quote: selected, selected: true,
                        identifier: "native.investment.price.review.previousSelection", locale: locale)
                } header: {
                    Text.shell("Previously selected price").foregroundStyle(Color.primary)
                }
            }
            Section {
                NativeInvestmentPriceReviewFacts(
                    quote: prepared.quote, selected: prepared.owner.selectedQuote?.id == prepared.quote.id,
                    identifier: "native.investment.price.review", locale: locale)
            } header: {
                Text.shell("Proposed price").foregroundStyle(Color.primary)
            }
        }
    }
#endif
