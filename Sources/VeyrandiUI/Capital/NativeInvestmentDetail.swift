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
        @State private var shown: NativeHoldingResult?
        @State private var part: NativeHoldingPart?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        struct TradeRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentTradeInput
            let spaceName: String?
        }
        private struct ShownResult: Equatable {
            let result: NativeHoldingResult?
            let covered: Bool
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
            let result = NativeHoldingResult.value(evaluated)
            return LumenList {
                if let source, let asset {
                    leadSection(source, asset: asset, result: result)
                    actionSection(source, asset: asset, hasValue: (shown ?? result)?.value != nil)
                    if let selected { Section { priceFacts(selected, asset: asset) } }
                    ownerSection(
                        source, asset: asset, evaluation: evaluated,
                        costAbove: ownsWhole(source) && (shown ?? result)?.isHeldOnly == true)
                    NativePriceHistory(asset: asset)
                    NativeInvestmentTradeHistory(source: source, focused: $focusedTrade) { trade in
                        reversalRoute = .init(position: source.position.id, target: .trade(trade.id))
                    }
                    NativeInvestmentActionHistory(source: source, asset: asset, locale: locale) { action in
                        reversalRoute = .init(position: source.position.id, target: .action(action.id))
                    }
                    if source.position.metadata.state.isActive {
                        NativeOwnerImageSection(owner: .holding(source.position.id), image: source.position.image)
                    }
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                }
            }
            .listSectionSpacing(.custom(12)).contentMargins(.top, 0, for: .scrollContent)
            .navigationTitle(Text.shell("Investment holding")).toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let source, let asset {
                    ToolbarItem(placement: .primaryAction) { more(source, asset: asset) }
                }
            }
            .task(id: ShownResult(result: result, covered: covered)) { await show(result) }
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

        private var covered: Bool {
            metadataRoute != nil || openingRoute != nil || priceRoute != nil || actionRoute != nil
                || tradeRoute != nil || reversalRoute != nil
        }

        private func show(_ result: NativeHoldingResult?) async {
            guard !covered, shown != result else { return }
            if shown == nil || hidden {
                shown = result
                return
            }
            do { try await Task.sleep(for: Motion.medium) } catch { return }
            withAnimation(reduceMotion ? nil : Motion.settle(Motion.long)) { shown = result }
        }

        @ViewBuilder private func leadSection(
            _ source: InvestmentHoldingPlan, asset: InvestmentAsset, result: NativeHoldingResult?
        ) -> some View {
            let displayed = shown ?? result
            Section {
                NativeHoldingLead(
                    name: asset.asset.definition.name, currency: source.costCurrency, result: displayed,
                    current: result,
                    missing: selected == nil || result?.value != nil
                        ? "No selected price" : "A current price is needed for valuation.",
                    part: $part
                ) { newPrice(asset) }
                .lumenOpenRows()
                if openingUnavailable { Text.shell("Opening changes are unavailable.").lumenOpenRows() }
                if metadataUnavailable { Text.shell("Asset details are unavailable.").lumenOpenRows() }
            }
            if let displayed {
                NativeHoldingParts(result: displayed, ownsWhole: ownsWhole(source), part: $part)
            }
        }

        private func ownsWhole(_ source: InvestmentHoldingPlan) -> Bool { source.position.basis.ownership == .one }

        private func ownerSection(
            _ source: InvestmentHoldingPlan, asset: InvestmentAsset, evaluation: InvestmentEvaluation?,
            costAbove: Bool
        ) -> some View {
            Section {
                number(
                    "Quantity", evaluation?.holding.value?.quantity,
                    id: "native.investment.currentQuantity")
                if !hidden {
                    fact(
                        "Quantity unit", asset.asset.definition.unitName, id: "native.investment.quantityUnit")
                }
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
                if !costAbove {
                    capitalAmount(
                        "Paid for the whole holding", evaluation?.holding.value?.currentBasis,
                        id: "native.investment.currentCost",
                        missing: evaluation?.holding.value == nil ? "Unavailable" : "Purchase cost unknown")
                }
                if !ownsWhole(source) {
                    Text.shell("The value counts your share. The purchase cost is for the whole holding.")
                        .font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                }
                fact("Currency", source.costCurrency.code, id: "native.investment.costCurrency")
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

        func newPrice(_ asset: InvestmentAsset) -> some View {
            Button {
                openPrice(asset, editing: nil)
            } label: {
                Text.shell("Add unit price")
            }
            .buttonStyle(.actionCapsule)
            .disabled(!asset.asset.metadata.state.isActive).accessibilityIdentifier("native.investment.price.new")
        }
    }
    extension NativeInvestmentDetail {
        func fact(_ title: LocalizedStringKey, _ value: String, id: String) -> some View {
            LabeledContent {
                Text(verbatim: value).foregroundStyle(Color.primary)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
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
