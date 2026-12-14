#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeNoncashFacts: View {
        let value: NoncashPosition
        let locale: Locale
        var corrected: NoncashValuation?
        var entered: NoncashValuation?
        @Environment(\.amountsHidden) private var hidden

        private var shown: NoncashValuation? {
            entered ?? value.valuations.map(\.date).max().flatMap { value.valuation(asOf: $0) }
        }

        var body: some View {
            Text(verbatim: hidden ? Localizer(locale: locale)("Account") : value.definition.name)
            Text.shell(value.definition.direction == .asset ? "Asset" : "Liability")
            LabeledContent {
                Text(verbatim: NativePortfolioText.percent(value.definition.ownership, locale: locale))
                    .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Ownership")
            }
            if let latest = shown {
                if let corrected {
                    LabeledContent {
                        OverviewAmount(money: corrected.value)
                    } label: {
                        Text.shell("Original valuation")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.noncash.review.original")
                }
                LabeledContent {
                    OverviewAmount(money: latest.value)
                } label: {
                    corrected == nil ? Text.shell("Valuation") : Text.shell("Corrected valuation")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.noncash.review.value")
                if let date = NativeFinancialDay.display(latest.date) {
                    LabeledContent {
                        Text(date, format: .dateTime.day().month().year()).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Date")
                    }
                }
                LabeledContent {
                    Text(verbatim: hidden ? Localizer(locale: locale)("Amounts are hidden") : latest.source)
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Source")
                }
            }
            Text.shell("Account balances stay unchanged.").font(.footnote)
        }
    }
#endif
