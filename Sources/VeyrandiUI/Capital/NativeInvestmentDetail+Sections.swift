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
            guard let cutoff = NativeFinancialDay.current(referenceDate), let read = ledger.financialRead,
                let original = try? NativeInvestmentOpeningPreparation.originalValues(source)
            else { openingUnavailable = true; return }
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
        func tradeSection(_ source: InvestmentHoldingPlan) -> some View {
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
        func openAction(_ source: InvestmentHoldingPlan, _ kind: NativeInvestmentActionRoute.Kind) {
            guard let cutoff = NativeFinancialDay.current(referenceDate), ledger.financialRead != nil else { return }
            actionRoute = .init(
                kind: kind,
                input: .init(source: source, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier))
        }
        func openTrade(_ source: InvestmentHoldingPlan, side: TradeSide) {
            guard let cutoff = NativeFinancialDay.current(referenceDate), ledger.financialRead != nil else { return }
            let name = shell.capturedSpace.name
            tradeRoute = .init(
                input: .init(
                    source: source, side: side, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier),
                spaceName: name)
        }
        func openPrice(_ asset: InvestmentAsset, editing: PriceObservation?) {
            guard let cutoff = NativeFinancialDay.current(referenceDate),
                let input = try? NativeInvestmentPriceInput(source: asset, cutoff: cutoff, editing: editing)
            else { return }
            priceRoute = .init(input: input, original: editing)
        }
        func number(_ title: LocalizedStringKey, _ value: ExactDecimal?, id: String) -> some View {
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
        func money(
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
#endif
