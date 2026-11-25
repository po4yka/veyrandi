public struct InvestmentAsset: Hashable, Sendable {
    public let asset: Asset
    public let quotes: [PriceObservation]
    public let selectedQuote: ScopedReference<PriceObservation>?
    public let maximumAgeBySource: [String: Double]
    public let actions: [CorporateAction]
    public let allocationTarget: ExactDecimal?
    public let manualFreshnessDays: Int
    public init(
        asset: Asset, quotes: [PriceObservation] = [], selectedQuote: ScopedReference<PriceObservation>? = nil,
        maximumAgeBySource: [String: Double] = [:], actions: [CorporateAction] = [],
        allocationTarget: ExactDecimal? = nil, manualFreshnessDays: Int = NoncashDefinition.defaultFreshnessDays
    ) throws {
        if let allocationTarget { try PlanningValidation.fraction(allocationTarget) }
        guard NoncashDefinition.freshnessRange.contains(manualFreshnessDays) else {
            throw DomainValidationError.outOfRange("manual price freshness")
        }
        self.manualFreshnessDays = manualFreshnessDays
        self.allocationTarget = allocationTarget
        guard quotes.count <= 4096, actions.count <= 4096 else {
            throw DomainValidationError.outOfRange("asset history")
        }
        try CapitalArithmetic.scoped(quotes, space: asset.metadata.spaceID)
        try CapitalArithmetic.scoped(actions, space: asset.metadata.spaceID)
        guard quotes.allSatisfy({ $0.asset.id == asset.id }), actions.allSatisfy({ $0.asset.id == asset.id }) else {
            throw DomainValidationError.missingReference("investment asset history owner")
        }
        if let selectedQuote {
            try selectedQuote.require(spaceID: asset.metadata.spaceID)
            guard quotes.contains(where: { $0.id == selectedQuote.id }) else {
                throw DomainValidationError.missingReference("selected investment quote")
            }
        }
        guard maximumAgeBySource.values.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            throw DomainValidationError.outOfRange("investment quote freshness")
        }
        self.asset = asset; self.quotes = quotes; self.selectedQuote = selectedQuote
        self.maximumAgeBySource = maximumAgeBySource; self.actions = actions
    }
}

extension InvestmentAsset {
    func replacing(asset: Asset? = nil, actions: [CorporateAction]) throws -> InvestmentAsset {
        try .init(
            asset: asset ?? self.asset, quotes: quotes, selectedQuote: selectedQuote,
            maximumAgeBySource: maximumAgeBySource, actions: actions, allocationTarget: allocationTarget,
            manualFreshnessDays: manualFreshnessDays)
    }

    public func replacing(allocationTarget: ExactDecimal?) throws -> InvestmentAsset {
        try .init(
            asset: asset, quotes: quotes, selectedQuote: selectedQuote, maximumAgeBySource: maximumAgeBySource,
            actions: actions, allocationTarget: allocationTarget, manualFreshnessDays: manualFreshnessDays)
    }

    public func isStale(_ quote: PriceObservation, asOf day: FinancialDate) -> Bool {
        guard case .manual = quote.basis.origin else { return false }
        return quote.basis.financialDate.days(to: day) > manualFreshnessDays
    }
}

public struct InvestmentHoldingRecords: Hashable, Sendable {
    public let movements: [AssetMovement]
    public let lots: [CostLot]
    public let trades: [Trade]
    public let disposals: [LotDisposal]
    public let acquisitionTrades: [EntityID<CostLot>: ScopedReference<Trade>]
    public let cashSelections: [TradeCashSelection]
    public let corporateLots: [CorporateLotAdjustment]
    public let movementCosts: [EntityID<AssetMovement>: ExactQuantity]
    public let basisTreatments: [EntityID<CorporateAction>: CorporateBasisTreatment]
    public let adjustmentCosts: [EntityID<CorporateAction>: Money]
    public init(
        movements: [AssetMovement] = [], lots: [CostLot] = [], trades: [Trade] = [], disposals: [LotDisposal] = [],
        acquisitionTrades: [EntityID<CostLot>: ScopedReference<Trade>] = [:], cashSelections: [TradeCashSelection] = [],
        corporateLots: [CorporateLotAdjustment] = [], movementCosts: [EntityID<AssetMovement>: ExactQuantity] = [:],
        basisTreatments: [EntityID<CorporateAction>: CorporateBasisTreatment] = [:],
        adjustmentCosts: [EntityID<CorporateAction>: Money] = [:]
    ) {
        self.movements = movements; self.lots = lots; self.trades = trades; self.disposals = disposals
        self.acquisitionTrades = acquisitionTrades; self.cashSelections = cashSelections
        self.corporateLots = corporateLots
        self.movementCosts = movementCosts; self.basisTreatments = basisTreatments
        self.adjustmentCosts = adjustmentCosts
    }
    public var openingLot: CostLot? {
        let candidates = lots.filter { acquisitionTrades[$0.id] == nil }
        return candidates.first { $0.metadata.state.hasFinancialEffect } ?? candidates.first
    }
}

public struct InvestmentHoldingPlan: Hashable, Sendable {
    public let position: AssetPosition
    public let costCurrency: Currency
    public let records: InvestmentHoldingRecords
    public init(position: AssetPosition, costCurrency: Currency, records: InvestmentHoldingRecords = .init()) throws {
        if let cost = position.basis.cost { try cost.require(currency: costCurrency) }
        try CapitalArithmetic.scoped(records.movements, space: position.metadata.spaceID)
        try CapitalArithmetic.scoped(records.lots, space: position.metadata.spaceID)
        try CapitalArithmetic.scoped(records.trades, space: position.metadata.spaceID)
        try CapitalArithmetic.scoped(records.disposals, space: position.metadata.spaceID)
        self.position = position; self.costCurrency = costCurrency; self.records = records
    }
    public func chainActions(asset: InvestmentAsset, assets: [InvestmentAsset]) -> [CorporateAction] {
        chain(asset: asset, assets: assets, earlierTargetActions: false)
    }

    private func chain(
        asset: InvestmentAsset, assets: [InvestmentAsset], earlierTargetActions: Bool
    ) -> [CorporateAction] {
        var result: [CorporateAction] = []
        var included: Set<EntityID<CorporateAction>> = []
        var current = asset
        var after = position.basis.asOf
        var isSource = true
        while true {
            let conversion = current.actions.filter {
                guard case .conversion = $0.kind else { return false }
                return $0.metadata.state.hasFinancialEffect && $0.date > after
            }.min { $0.date < $1.date }
            for action in current.actions
            where (conversion.map { action.date <= $0.date } ?? true)
                && (isSource || earlierTargetActions || action.date > after)
                && included.insert(action.id).inserted
            {
                result.append(action)
            }
            guard let conversion, case .conversion(let target, _) = conversion.kind,
                let next = assets.first(where: { $0.asset.id == target.id })
            else { return result }
            current = next
            after = conversion.date
            isSource = false
        }
    }
    public func holdingInput(
        asset: InvestmentAsset, assets: [InvestmentAsset] = [], events: [LedgerEvent], units: [AccountUnit]
    ) -> AssetPositionInput {
        .init(
            position: position, asset: asset.asset, movements: records.movements,
            actions: chain(asset: asset, assets: assets, earlierTargetActions: true),
            adjustmentCosts: records.adjustmentCosts, movementCosts: records.movementCosts,
            basisTreatments: records.basisTreatments, events: events, accountUnits: units)
    }
    public func costInput(
        asset: InvestmentAsset, assets: [InvestmentAsset] = [], events: [LedgerEvent], units: [AccountUnit]
    ) -> CostBasisRecords {
        let base = CostBasisRecords(
            position: position, lots: records.lots, trades: records.trades,
            disposals: records.disposals, events: events, accountUnits: units)
        return .init(
            base: base, actions: chainActions(asset: asset, assets: assets),
            acquisitionTrades: records.acquisitionTrades,
            cashSelections: records.cashSelections, corporateLots: records.corporateLots)
    }
}

extension AssetHolding {
    public func pricedAsset(source: InvestmentAsset, assets: [InvestmentAsset]) -> InvestmentAsset {
        assets.first { $0.asset.id == asset.id } ?? source
    }
}
