import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateInvestmentOwner(_ operation: LedgerCommandOperation, at instant: Date) throws {
        switch operation {
        case .reviewedInvestmentOpening(let value): try acceptInvestmentOpening(value, at: instant)
        case .reviewedInvestmentTrade(let value): try acceptInvestmentTrade(value, at: instant)
        case .investmentAsset(let value): try updateInvestmentAsset(value, at: instant)
        case .investmentHolding(let value): try updateInvestmentHolding(value, at: instant)
        default: throw DomainValidationError.invalidValue("investment owner command")
        }
    }
    private mutating func updateInvestmentAsset(_ value: InvestmentAsset, at instant: Date) throws {
        let old = assets.first { $0.asset.id == value.asset.id }
        if let old {
            guard Set(old.quotes.map(\.id)).isSubset(of: Set(value.quotes.map(\.id))), old.actions == value.actions
            else {
                throw DomainValidationError.invalidState("investment history removal or unreviewed action")
            }
        } else if !value.actions.isEmpty {
            throw DomainValidationError.invalidState("investment action requires review")
        }
        let asset = Asset(
            id: value.asset.id,
            metadata: try revisionRules.rebasedMetadata(
                value.asset.metadata, previous: old?.asset.metadata, at: instant),
            definition: value.asset.definition)
        let quotes = try value.quotes.map { quote in
            let prior = old?.quotes.first { $0.id == quote.id }
            if prior == quote { return quote }
            return try PriceObservation(
                id: quote.id,
                metadata: revisionRules.rebasedMetadata(quote.metadata, previous: prior?.metadata, at: instant),
                asset: quote.asset, basis: quote.basis)
        }
        let updated = try InvestmentAsset(
            asset: asset, quotes: quotes, selectedQuote: value.selectedQuote,
            maximumAgeBySource: value.maximumAgeBySource, actions: value.actions,
            allocationTarget: value.allocationTarget,
            manualFreshnessDays: value.manualFreshnessDays)
        assets.upsert(updated, id: \.asset.id)
    }
    private mutating func updateInvestmentHolding(_ value: InvestmentHoldingPlan, at instant: Date) throws {
        let old = holdings.first { $0.position.id == value.position.id }
        if let old {
            guard old.records == value.records, old.position.asset == value.position.asset else {
                throw DomainValidationError.invalidState("investment history requires reviewed command")
            }
            let effective =
                old.records.movements.contains { $0.metadata.state.hasFinancialEffect }
                || old.records.trades.contains { $0.metadata.state.hasFinancialEffect }
            if effective {
                guard old.position.basis == value.position.basis, old.costCurrency == value.costCurrency,
                    old.position.account == value.position.account
                else {
                    throw DomainValidationError.invalidState("historical investment anchor")
                }
            }
        } else {
            guard value.records.movements.isEmpty, value.records.trades.isEmpty, value.records.disposals.isEmpty else {
                throw DomainValidationError.invalidState("investment history requires reviewed command")
            }
        }
        let position = try AssetPosition(
            id: value.position.id,
            metadata: revisionRules.rebasedMetadata(
                value.position.metadata, previous: old?.position.metadata, at: instant),
            asset: value.position.asset, account: value.position.account, basis: value.position.basis,
            includedInNetWorth: value.position.includedInNetWorth, image: value.position.image)
        holdings.upsert(
            try .init(position: position, costCurrency: value.costCurrency, records: value.records), id: \.position.id)
    }
}
