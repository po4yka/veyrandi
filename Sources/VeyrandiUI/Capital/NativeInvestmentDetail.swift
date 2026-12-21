#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentDetail: View {
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        let positionID: EntityID<AssetPosition>
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.locale) var locale
        @Environment(\.amountsHidden) var hidden
        @Environment(ShellState.self) var shell
        @State var tradeRoute: TradeRoute?
        @State var priceRoute: PriceRoute?
        @State var openingRoute: NativeInvestmentOpeningRoute?
        @State var openingUnavailable = false
        @State var metadataRoute: NativeInvestmentMetadataRoute?
        @State var metadataUnavailable = false
        @State var reversalRoute: NativeInvestmentReversalRoute?
        @State var actionRoute: NativeInvestmentActionRoute?
        @AccessibilityFocusState var focusedTrade: EntityID<Trade>?
        @State var lastReversed: EntityID<Trade>?
        struct TradeRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentTradeInput
            let spaceName: String?
        }
        struct PriceRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentPriceInput
            let original: PriceObservation?
        }
        var source: InvestmentHoldingPlan? {
            ledger.book?.capital.holdings.first { $0.position.id == positionID }
        }
        var asset: InvestmentAsset? {
            guard let source else { return nil }
            return ledger.book?.capital.assets.first { $0.asset.id == source.position.asset.id }
        }
        var calculation: InvestmentEvaluation? {
            guard let source, let read = ledger.financialRead, let cutoff = ledger.financialDay(referenceDate)
            else {
                return nil
            }
            return NativeInvestmentCalculation.value(source, read: read, cutoff: cutoff, at: ledger.now())
        }
        var body: some View {
            let evaluated = calculation
            return LumenList {
                if let source, let asset {
                    ownerSection(source, asset: asset, evaluation: evaluated)
                    if source.position.metadata.state.isActive {
                        NativeOwnerImageSection(owner: .holding(source.position.id), image: source.position.image)
                    }
                    Section {
                        Button {
                            openOpening(source, asset: asset)
                        } label: {
                            Text.shell("Edit opening")
                        }
                        .disabled(!source.position.metadata.state.isActive || !asset.asset.metadata.state.isActive)
                        .accessibilityIdentifier("native.investment.opening.edit").nativeWriteControl()
                        if openingUnavailable { Text.shell("Opening changes are unavailable.") }
                    }
                    Section {
                        Button {
                            openMetadata(asset)
                        } label: {
                            Text.shell("Edit asset details")
                        }
                        .disabled(!asset.asset.metadata.state.isActive || ledger.isSaving || ledger.isLoading)
                        .accessibilityIdentifier("native.investment.asset.edit").nativeWriteControl()
                        if metadataUnavailable { Text.shell("Asset details are unavailable.") }
                    }
                    tradeSection(source)
                    NativeInvestmentTradeHistory(source: source, focused: $focusedTrade) { trade in
                        reversalRoute = .init(position: source.position.id, target: .trade(trade.id))
                    }
                    NativeInvestmentActionHistory(source: source, asset: asset, locale: locale) { action in
                        reversalRoute = .init(position: source.position.id, target: .action(action.id))
                    }
                    priceSection(asset, needsPrice: evaluated?.valuation?.value == nil)
                    NativePriceHistory(asset: asset)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                }
            }
            .navigationTitle(Text.shell("Investment holding")).toolbarTitleDisplayMode(.inline)
            .sheet(item: $metadataRoute) { route in
                NativeInvestmentMetadataForm(route: route, locale: locale)
            }
            .sheet(item: $openingRoute) { route in
                NativeInvestmentOpeningForm(route: route, locale: locale)
            }
            .sheet(item: $priceRoute) { route in
                NativeInvestmentPriceForm(input: route.input, original: route.original, locale: locale)
            }
            .sheet(item: $actionRoute) { route in NativeInvestmentActionForm(route: route, locale: locale) }
            .sheet(item: $tradeRoute) { route in
                NativeInvestmentTradeForm(input: route.input, locale: locale, spaceName: route.spaceName)
            }
            .sheet(
                item: $reversalRoute, onDismiss: { focusedTrade = lastReversed },
                content: { route in NativeInvestmentReversalForm(route: route, locale: locale) }
            )
            .onChange(of: reversalRoute?.trade) { _, trade in if let trade { lastReversed = trade } }
        }
        func ownerSection(
            _ source: InvestmentHoldingPlan, asset: InvestmentAsset, evaluation: InvestmentEvaluation?
        ) -> some View {
            Section {
                identityFacts(source, asset: asset)
                number(
                    "Quantity", evaluation?.holding.value?.quantity,
                    id: "native.investment.currentQuantity")
                LabeledContent {
                    if hidden {
                        HiddenCapitalValue()
                    } else {
                        Text(
                            verbatim: Localizer(locale: locale).ownershipPercent(source.position.basis.ownership)
                        ).foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Your share")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(
                    "native.investment.currentOwnership")
                capitalAmount(
                    "Paid for the whole holding", evaluation?.holding.value?.currentBasis,
                    id: "native.investment.currentCost",
                    missing: evaluation?.holding.value == nil ? "Unavailable" : "Purchase cost unknown")
                money(
                    "Value of your share", evaluation?.valuation?.value?.originalValue,
                    id: "native.investment.currentValue")
                if let gain = NativeInvestmentCalculation.gain(evaluation) {
                    NativeDebtAmountRow("Gain or loss", exact: gain, id: "native.investment.gain")
                }
                if let date = NativeFinancialDay.display(source.position.basis.asOf) {
                    LabeledContent {
                        Text(date, style: .date).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Held since")
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.positionDate")
                }
                NativeHoldingInclusionToggle(source: source)
            }
        }

        func identityFacts(_ source: InvestmentHoldingPlan, asset: InvestmentAsset) -> some View {
            Group {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : asset.asset.definition.name
                )
                if !hidden {
                    LabeledContent {
                        Text(verbatim: asset.asset.definition.unitName).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Quantity unit")
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.quantityUnit")
                }
                LabeledContent {
                    Text(verbatim: source.costCurrency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.costCurrency")
            }
        }
        func priceSection(_ asset: InvestmentAsset, needsPrice: Bool) -> some View {
            Section {
                if let selected {
                    priceFacts(selected, asset: asset)
                } else {
                    Text.shell("No selected price")
                }
                if needsPrice {
                    Text.shell("A current price is needed for valuation.").font(Font.allo(.footnote)).foregroundStyle(
                        Color.primary)
                }
                Button {
                    openPrice(asset, editing: nil)
                } label: {
                    Text.shell("Add unit price")
                }
                .buttonStyle(.actionCapsule)
                .disabled(!asset.asset.metadata.state.isActive).accessibilityIdentifier(
                    "native.investment.price.new")
                Text.shell("The value counts your share. The purchase cost is for the whole holding.").font(
                    Font.allo(.footnote)
                )
                .foregroundStyle(Color.primary)
            }
        }

    }
    extension NativeInvestmentDetail {
        func capitalAmount(
            _ title: LocalizedStringKey, _ quantity: ExactQuantity?, id: String,
            missing: LocalizedStringKey = "Unavailable"
        ) -> some View {
            let formatted = quantity.flatMap { Localizer(locale: locale).capitalAmount($0) }
            return LabeledContent {
                if hidden {
                    HiddenCapitalValue()
                } else if let formatted {
                    Text(verbatim: formatted).monospacedDigit().foregroundStyle(Color.primary)
                } else {
                    Text.shell(missing).foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
