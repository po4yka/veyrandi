#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentMetadataFacts: View {
        let value: NativeInvestmentMetadataPrepared
        let locale: Locale
        let spaceName: String?
        let accepted: Bool
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: hidden ? Localizer(locale: locale)("Amounts are hidden") : spaceName ?? "")
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Space")
                }
                Text.shell("Changes this asset in every holding. Quantities, costs and prices stay unchanged.")
                    .font(Font.allo(.footnote)).fixedSize(horizontal: false, vertical: true)
            }
            snapshot(value.original, title: "Original asset details", prefix: "native.investment.asset.original")
            snapshot(
                value.owner, title: accepted ? "Saved asset details" : "Proposed asset details",
                prefix: "native.investment.asset.corrected")
        }
        private func snapshot(_ asset: InvestmentAsset, title: LocalizedStringKey, prefix: String) -> some View {
            Section {
                row(
                    "Asset name", NativeNameMask.name(asset.asset.definition.name, hidden: hidden),
                    id: prefix + ".name", isName: true)
                row("Symbol", asset.asset.definition.symbol, id: prefix + ".symbol")
                row("Quantity unit", asset.asset.definition.unitName, id: prefix + ".unitName")
                LabeledContent {
                    Text(verbatim: asset.asset.definition.quantityPrecision.formatted(.number.locale(locale)))
                        .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Decimal places")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".precision")
                LabeledContent {
                    Text(verbatim: asset.manualFreshnessDays.formatted(.number.locale(locale))).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Price freshness, days")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".freshness")
                selectedPrice(asset, prefix: prefix)
            } header: {
                Text.shell(title)
            }
        }
        @ViewBuilder private func selectedPrice(_ asset: InvestmentAsset, prefix: String) -> some View {
            if let quote = asset.quotes.first(where: { $0.id == asset.selectedQuote?.id }) {
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(quote.basis.unitPrice))
                            .monospacedDigit().fixedSize(horizontal: false, vertical: true)
                    }
                } label: {
                    Text.shell("Selected unit price").fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".selectedPrice")
                LabeledContent {
                    Text(verbatim: quote.basis.unitPrice.currency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Price currency")
                }
            }
        }
        private func row(_ title: LocalizedStringKey, _ value: String?, id: String, isName: Bool = false) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell(title).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                if hidden && !isName {
                    Text.shell("Amounts are hidden")
                } else if let value {
                    Text(verbatim: value).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text.shell("No symbol")
                }
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
