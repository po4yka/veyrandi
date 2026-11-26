#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let positionID: EntityID<AssetPosition>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(ShellState.self) private var shell
        @State private var tradeRoute: TradeRoute?
        @State private var priceRoute: PriceRoute?
        @State private var openingRoute: NativeInvestmentOpeningRoute?
        @State private var openingUnavailable = false
        @State private var metadataRoute: NativeInvestmentMetadataRoute?
        @State private var metadataUnavailable = false
        @State private var reversalRoute: NativeInvestmentReversalRoute?
        @State private var actionRoute: NativeInvestmentActionRoute?
        @AccessibilityFocusState private var focusedTrade: EntityID<Trade>?
        @State private var lastReversed: EntityID<Trade>?
        private struct TradeRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentTradeInput
            let spaceName: String?
        }
        private struct PriceRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentPriceInput
            let original: PriceObservation?
        }
        private var source: InvestmentHoldingPlan? {
            ledger.book?.capital.holdings.first { $0.position.id == positionID }
        }
        private var asset: InvestmentAsset? {
            guard let source else { return nil }
            return ledger.book?.capital.assets.first { $0.asset.id == source.position.asset.id }
        }
        private var calculation: InvestmentEvaluation? {
            guard let source, let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate)
            else {
                return nil
            }
            return try? InvestmentEngine.evaluate(source, read: read, cutoff: cutoff, at: Date())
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
        private func ownerSection(
            _ source: InvestmentHoldingPlan, asset: InvestmentAsset, evaluation: InvestmentEvaluation?
        ) -> some View {
            Section {
                identityFacts(source, asset: asset)
                number(
                    "Position quantity", evaluation?.holding.value?.quantity,
                    id: "native.investment.currentQuantity")
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                    } else {
                        Text(
                            verbatim: Localizer(locale: locale).ownershipPercent(source.position.basis.ownership)
                        ).foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Ownership")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(
                    "native.investment.currentOwnership")
                capitalAmount(
                    "Full position cost basis", evaluation?.holding.value?.currentBasis,
                    id: "native.investment.currentCost",
                    missing: evaluation?.holding.value == nil ? "Unavailable" : "Unknown cost basis")
                money(
                    "Owned market value", evaluation?.valuation?.value?.originalValue,
                    id: "native.investment.currentValue")
                if let date = NativeFinancialDay.display(source.position.basis.asOf) {
                    LabeledContent {
                        Text(date, style: .date).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Position date")
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.positionDate")
                }
                NativeHoldingInclusionToggle(source: source)
            }
        }

        private func identityFacts(_ source: InvestmentHoldingPlan, asset: InvestmentAsset) -> some View {
            Group {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : asset.asset.definition.name
                )
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden") : asset.asset.definition.unitName
                    ).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Quantity unit")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.quantityUnit")
                LabeledContent {
                    Text(verbatim: source.costCurrency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Cost currency")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.costCurrency")
            }
        }
        private func priceSection(_ asset: InvestmentAsset, needsPrice: Bool) -> some View {
            Section {
                if let selected {
                    priceFacts(selected, asset: asset)
                } else {
                    Text.shell("No selected price")
                }
                if needsPrice {
                    Text.shell("A current price is needed for valuation.").font(.footnote).foregroundStyle(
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
                Text.shell("Valuation uses ownership. Cost basis describes the full position.").font(.footnote)
                    .foregroundStyle(Color.primary)
            }
        }

    }
    extension NativeInvestmentDetail {
        private func priceFacts(_ selected: PriceObservation, asset: InvestmentAsset) -> some View {
            Group {
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(selected.basis.unitPrice))
                            .foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Selected unit price")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(
                    "native.investment.selectedPrice")
                if let day = NativeFinancialDay.current(referenceDate), asset.isStale(selected, asOf: day) {
                    Text.shell("This price is older than its freshness limit.")
                        .accessibilityIdentifier("native.investment.price.stale")
                }
                LabeledContent {
                    Text(verbatim: selected.basis.unitPrice.currency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Price currency")
                }
                priceOriginFacts(selected)
                if case .manual = selected.basis.origin {
                    Button {
                        openPrice(asset, editing: selected)
                    } label: {
                        Text.shell("Edit unit price")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.investment.price.edit").nativeWriteControl()
                }
            }
        }
        private func priceOriginFacts(_ selected: PriceObservation) -> some View {
            Group {
                if let date = NativeFinancialDay.display(selected.basis.financialDate) {
                    LabeledContent {
                        Text(date, style: .date).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Price date")
                    }
                }
                LabeledContent {
                    VStack(alignment: .trailing) {
                        Text(selected.basis.observedAt, style: .date).foregroundStyle(Color.primary)
                        Text(selected.basis.observedAt, style: .time).foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Price observed")
                }
                LabeledContent {
                    Text(
                        verbatim: NativeInvestmentPriceOriginLabel.text(
                            selected.basis.origin, hidden: hidden, locale: locale)
                    ).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Price source")
                }
            }
        }
        private func openOpening(_ source: InvestmentHoldingPlan, asset: InvestmentAsset) {
            guard let cutoff = NativeFinancialDay.current(referenceDate), let read = ledger.financialRead,
                let original = try? NativeInvestmentOpeningPreparation.originalValues(source)
            else { openingUnavailable = true; return }
            let name = shell.capturedSpace.name
            openingUnavailable = false
            openingRoute = .init(
                input: .init(source: source, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier),
                original: original, asset: asset, basis: read.basis, spaceName: name)
        }
        private func openMetadata(_ asset: InvestmentAsset) {
            guard let read = ledger.financialRead, read.ledger.capital.assets.contains(asset),
                asset.asset.metadata.state.isActive
            else { metadataUnavailable = true; return }
            metadataUnavailable = false
            metadataRoute = .init(input: .init(source: asset), basis: read.basis, spaceName: shell.capturedSpace.name)
        }
        private var selected: PriceObservation? {
            guard let asset else { return nil }
            return asset.quotes.first { $0.id == asset.selectedQuote?.id }
        }
        private func tradeSection(_ source: InvestmentHoldingPlan) -> some View {
            Section {
                Button {
                    openTrade(source, side: .buy)
                } label: {
                    Text.shell("Record buy")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.investment.trade.buy").nativeWriteControl()
                Button {
                    openTrade(source, side: .sell)
                } label: {
                    Text.shell("Record sell")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.investment.trade.sell").nativeWriteControl()
                Button {
                    openAction(source, .distribution)
                } label: {
                    Text.shell("Record distribution")
                }
                .accessibilityIdentifier("native.investment.action.distribution").nativeWriteControl()
                Button {
                    openAction(source, .split)
                } label: {
                    Text.shell("Stock split")
                }
                .accessibilityIdentifier("native.investment.action.split").nativeWriteControl()
                Button {
                    openAction(source, .correction)
                } label: {
                    Text.shell("Correct quantity")
                }
                .accessibilityIdentifier("native.investment.action.correction").nativeWriteControl()
            }.disabled(!source.position.metadata.state.isActive)
        }
        private func openAction(_ source: InvestmentHoldingPlan, _ kind: NativeInvestmentActionRoute.Kind) {
            guard let cutoff = NativeFinancialDay.current(referenceDate), ledger.financialRead != nil else { return }
            actionRoute = .init(
                kind: kind,
                input: .init(source: source, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier))
        }
        private func openTrade(_ source: InvestmentHoldingPlan, side: TradeSide) {
            guard let cutoff = NativeFinancialDay.current(referenceDate), ledger.financialRead != nil else { return }
            let name = shell.capturedSpace.name
            tradeRoute = .init(
                input: .init(
                    source: source, side: side, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier),
                spaceName: name)
        }
        private func openPrice(_ asset: InvestmentAsset, editing: PriceObservation?) {
            guard let cutoff = NativeFinancialDay.current(referenceDate),
                let input = try? NativeInvestmentPriceInput(source: asset, cutoff: cutoff, editing: editing)
            else { return }
            priceRoute = .init(input: input, original: editing)
        }
        private func number(_ title: LocalizedStringKey, _ value: ExactDecimal?, id: String) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let value {
                    Text(
                        verbatim: value.decimalValue.formatted(
                            .number.locale(locale).precision(.fractionLength(0...38)))
                    ).monospacedDigit().foregroundStyle(Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        private func money(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, id: String,
            missing: LocalizedStringKey = "Unavailable"
        ) -> some View {
            let projected = value.flatMap { quantity -> QuantizedMoney? in
                guard case .money(let currency) = quantity.unit else { return nil }
                return try? MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits))
            }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let projected {
                    Text(
                        verbatim: (projected.quantization.wasRounded ? "≈ " : "")
                            + Localizer(locale: locale).money(projected.money)
                    ).monospacedDigit().foregroundStyle(Color.primary)
                } else {
                    Text.shell(missing).foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }

    extension NativeInvestmentDetail {
        private func capitalAmount(
            _ title: LocalizedStringKey, _ quantity: ExactQuantity?, id: String,
            missing: LocalizedStringKey = "Unavailable"
        ) -> some View {
            let formatted = quantity.flatMap { Localizer(locale: locale).capitalAmount($0) }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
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
