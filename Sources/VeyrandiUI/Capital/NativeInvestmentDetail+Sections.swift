#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeInvestmentDetail {
        func priceFacts(_ selected: PriceObservation, asset: InvestmentAsset) -> some View {
            Group {
                LabeledContent {
                    if hidden {
                        HiddenCapitalValue()
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(selected.basis.unitPrice))
                            .foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Selected unit price")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(
                    "native.investment.selectedPrice")
                if let day = ledger.financialDay(referenceDate), asset.isStale(selected, asOf: day) {
                    Text.shell("This price is older than its freshness limit.")
                        .accessibilityIdentifier("native.investment.price.stale")
                }
                fact(
                    "Price currency", selected.basis.unitPrice.currency.code, id: "native.investment.priceCurrency")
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
        func priceOriginFacts(_ selected: PriceObservation) -> some View {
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
        func openOpening(_ source: InvestmentHoldingPlan, asset: InvestmentAsset) {
            guard let cutoff = ledger.financialDay(referenceDate), let read = ledger.financialRead else {
                openingUnavailable = true
                return
            }
            let original: NativeInvestmentOpeningValues
            do {
                original = try NativeInvestmentOpeningPreparation.originalValues(source)
            } catch {
                openingUnavailable = true
                return
            }
            let name = shell.capturedSpace.name
            openingUnavailable = false
            openingRoute = .init(
                input: .init(source: source, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier),
                original: original, asset: asset, basis: read.basis, spaceName: name)
        }
        func openMetadata(_ asset: InvestmentAsset) {
            guard let read = ledger.financialRead, read.ledger.capital.assets.contains(asset),
                asset.asset.metadata.state.isActive
            else { metadataUnavailable = true; return }
            metadataUnavailable = false
            metadataRoute = .init(input: .init(source: asset), basis: read.basis, spaceName: shell.capturedSpace.name)
        }
        var selected: PriceObservation? {
            guard let asset else { return nil }
            return asset.quotes.first { $0.id == asset.selectedQuote?.id }
        }
    }
    extension NativeInvestmentDetail {
        func actionSection(_ source: InvestmentHoldingPlan, asset: InvestmentAsset, hasValue: Bool) -> some View {
            Section {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        if hasValue { newPrice(asset) }
                        trades(source)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        if hasValue { newPrice(asset) }
                        HStack(spacing: 8) { trades(source) }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        if hasValue { newPrice(asset) }
                        trades(source)
                    }
                }
                .lumenOpenRows()
            }
        }
        private func trades(_ source: InvestmentHoldingPlan) -> some View {
            Group {
                Button {
                    openTrade(source, side: .buy)
                } label: {
                    Text.shell("Record purchase")
                }
                .accessibilityIdentifier("native.investment.trade.buy")
                Button {
                    openTrade(source, side: .sell)
                } label: {
                    Text.shell("Record sale")
                }
                .accessibilityIdentifier("native.investment.trade.sell")
            }
            .buttonStyle(.actionCapsule).nativeWriteControl().disabled(!source.position.metadata.state.isActive)
        }
        func more(_ source: InvestmentHoldingPlan, asset: InvestmentAsset) -> some View {
            Menu {
                Section {
                    action("Record distribution", .distribution, source: source)
                    action("Stock split", .split, source: source)
                    action("Correct quantity", .correction, source: source)
                }
                .disabled(!source.position.metadata.state.isActive)
                Section {
                    Button {
                        openOpening(source, asset: asset)
                    } label: {
                        Text.shell("Edit opening")
                    }
                    .disabled(!source.position.metadata.state.isActive || !asset.asset.metadata.state.isActive)
                    Button {
                        openMetadata(asset)
                    } label: {
                        Text.shell("Edit asset details")
                    }
                    .disabled(!asset.asset.metadata.state.isActive || ledger.isSaving || ledger.isLoading)
                }
            } label: {
                Label {
                    Text.shell("More")
                } icon: {
                    Image(systemName: "ellipsis")
                }
            }
            .accessibilityIdentifier("native.investment.more").nativeWriteControl()
        }
        private func action(
            _ title: LocalizedStringKey, _ kind: NativeInvestmentActionRoute.Kind, source: InvestmentHoldingPlan
        ) -> some View {
            Button {
                openAction(source, kind)
            } label: {
                Text.shell(title)
            }
        }
        func openAction(_ source: InvestmentHoldingPlan, _ kind: NativeInvestmentActionRoute.Kind) {
            guard let cutoff = ledger.financialDay(referenceDate), ledger.financialRead != nil else { return }
            actionRoute = .init(
                kind: kind,
                input: .init(source: source, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier))
        }
        func openTrade(_ source: InvestmentHoldingPlan, side: TradeSide) {
            guard let cutoff = ledger.financialDay(referenceDate), ledger.financialRead != nil else { return }
            let name = shell.capturedSpace.name
            tradeRoute = .init(
                input: .init(
                    source: source, side: side, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier),
                spaceName: name)
        }
        func openPrice(_ asset: InvestmentAsset, editing: PriceObservation?) {
            guard let cutoff = ledger.financialDay(referenceDate),
                let input = NativeInvestmentPriceInput.value(source: asset, cutoff: cutoff, editing: editing)
            else { return }
            priceRoute = .init(input: input, original: editing)
        }
        func number(_ title: LocalizedStringKey, _ value: ExactDecimal?, id: String) -> some View {
            LabeledContent {
                if hidden {
                    HiddenCapitalValue()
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
    }
#endif
