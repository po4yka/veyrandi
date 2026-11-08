import Foundation

extension LedgerRestoreMapper {
    func investmentAsset(_ value: InvestmentAsset) throws -> InvestmentAsset {
        let asset = try Asset(
            id: id(value.asset.id), metadata: metadata(value.asset.metadata), definition: value.asset.definition)
        let quotes = try value.quotes.map { quote in
            try PriceObservation(
                id: id(quote.id), metadata: metadata(quote.metadata), asset: reference(quote.asset), basis: quote.basis)
        }
        return try .init(
            asset: asset, quotes: quotes, selectedQuote: value.selectedQuote.map(reference),
            maximumAgeBySource: value.maximumAgeBySource, actions: value.actions.map(investmentAction),
            allocationTarget: value.allocationTarget,
            manualFreshnessDays: value.manualFreshnessDays)
    }
    /// A same-position identity names a row of this space, so it moves with the record it names.
    func noncash(_ value: NoncashPosition) throws -> NoncashPosition {
        let old = value.definition
        let definition = try NoncashDefinition(
            name: old.name, direction: old.direction, ownership: old.ownership, freshnessDays: old.freshnessDays,
            includedInNetWorth: old.includedInNetWorth, economicIdentity: old.economicIdentity.map(economicIdentity),
            note: old.note)
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), definition: definition,
            valuations: value.valuations, archivedOn: value.archivedOn)
    }
    private func economicIdentity(_ value: String) -> String {
        let parts = value.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2, let raw = UUID(uuidString: parts[1]) else { return value }
        switch parts[0] {
        case "holding": return "holding:\(id(EntityID<AssetPosition>(raw)).rawValue)"
        case "debt": return "debt:\(id(EntityID<Debt>(raw)).rawValue)"
        case "unit": return "unit:\(id(EntityID<AccountUnit>(raw)).rawValue)"
        default: return value
        }
    }
    func investmentHolding(_ value: InvestmentHoldingPlan) throws -> InvestmentHoldingPlan {
        let position = try AssetPosition(
            id: id(value.position.id), metadata: metadata(value.position.metadata),
            asset: reference(value.position.asset), account: value.position.account.map(reference),
            basis: value.position.basis, includedInNetWorth: value.position.includedInNetWorth,
            image: value.position.image.map(reference))
        let records = value.records
        let acquisitions = try Dictionary(
            uniqueKeysWithValues: records.acquisitionTrades.map { (id($0.key), try reference($0.value)) })
        let costs = Dictionary(uniqueKeysWithValues: records.movementCosts.map { (id($0.key), $0.value) })
        let treatments = Dictionary(uniqueKeysWithValues: records.basisTreatments.map { (id($0.key), $0.value) })
        let adjustments = Dictionary(uniqueKeysWithValues: records.adjustmentCosts.map { (id($0.key), $0.value) })
        let selections = try records.cashSelections.map { value in
            try TradeCashSelection(trade: reference(value.trade), components: value.components.map(reference))
        }
        return try .init(
            position: position, costCurrency: value.costCurrency,
            records: .init(
                movements: records.movements.map(investmentMovement), lots: records.lots.map(investmentLot),
                trades: records.trades.map(investmentTrade), disposals: records.disposals.map(investmentDisposal),
                acquisitionTrades: acquisitions, cashSelections: selections,
                corporateLots: records.corporateLots.map(investmentCorporateLots), movementCosts: costs,
                basisTreatments: treatments, adjustmentCosts: adjustments))
    }
    private func investmentMovement(_ value: AssetMovement) throws -> AssetMovement {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), position: reference(value.position),
            definition: .init(
                kind: value.definition.kind, quantity: value.definition.quantity, date: value.definition.date,
                cashEvent: value.definition.cashEvent.map(reference)))
    }
    private func investmentLot(_ value: CostLot) throws -> CostLot {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), position: reference(value.position),
            basis: value.basis)
    }
    private func investmentTrade(_ value: Trade) throws -> Trade {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), position: reference(value.position),
            cashEvent: reference(value.cashEvent), terms: value.terms)
    }
    private func investmentDisposal(_ value: LotDisposal) throws -> LotDisposal {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), lot: reference(value.lot),
            trade: reference(value.trade), quantity: value.quantity)
    }
    private func investmentAction(_ value: CorporateAction) throws -> CorporateAction {
        let kind: CorporateActionKind
        switch value.kind {
        case .split, .distribution: kind = value.kind
        case .conversion(let target, let ratio): kind = try .conversion(target: reference(target), ratio: ratio)
        case .quantityAdjustment(let position, let increase, let quantity):
            kind = try .quantityAdjustment(position: reference(position), increase: increase, quantity: quantity)
        case .positionDistribution(let position, let amount, let event):
            kind = try .positionDistribution(position: reference(position), amount: amount, cashEvent: reference(event))
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), asset: reference(value.asset), date: value.date,
            kind: kind)
    }
    private func investmentCorporateLots(_ value: CorporateLotAdjustment) throws -> CorporateLotAdjustment {
        let lots = try value.lots.map { lot in
            try CostInventoryLot(
                lot: reference(lot.lot), acquired: lot.acquired, quantity: lot.quantity, cost: lot.cost)
        }
        return try .init(
            action: reference(value.action), lots: lots, basis: value.basis, addedLot: value.addedLot.map(id))
    }
}
