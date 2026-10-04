public struct CostInventoryLot: Hashable, Sendable {
    public let lot: ScopedReference<CostLot>
    public let acquired: FinancialDate
    public let quantity: ExactDecimal
    public let cost: ExactQuantity?
    public init(
        lot: ScopedReference<CostLot>, acquired: FinancialDate, quantity: ExactDecimal, cost: ExactQuantity?
    ) throws {
        guard !quantity.isNegative else { throw DomainValidationError.outOfRange("inventory quantity") }
        if let cost {
            guard case .money = cost.unit, !cost.value.isNegative, quantity.isPositive || cost.value.isZero else {
                throw DomainValidationError.invalidValue("inventory cost")
            }
        }
        self.lot = lot
        self.acquired = acquired
        self.quantity = quantity
        self.cost = cost
    }
}
public struct CostBasisInventory: Hashable, Sendable {
    public let position: ScopedReference<AssetPosition>
    public let currency: Currency
    public let lots: [CostInventoryLot]
    public let inputs: [CalculationInputRevision]
    public init(
        position: ScopedReference<AssetPosition>, currency: Currency, lots: [CostInventoryLot],
        inputs: [CalculationInputRevision] = []
    ) throws {
        try PlanningValidation.unique(lots.map(\.lot))
        for lot in lots {
            try lot.lot.require(spaceID: position.spaceID)
            if let cost = lot.cost { try cost.unit.requireMatching(.money(currency)) }
        }
        self.position = position
        self.currency = currency
        self.lots = lots
        self.inputs = inputs
    }
    public func transferred(to position: ScopedReference<AssetPosition>) throws -> Self {
        try position.require(spaceID: self.position.spaceID)
        return try Self(position: position, currency: currency, lots: lots, inputs: inputs)
    }
}
public struct SpecificLotQuantity: Hashable, Sendable {
    public let lot: ScopedReference<CostLot>
    public let quantity: ExactDecimal
    public init(lot: ScopedReference<CostLot>, quantity: ExactDecimal) throws {
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("selected lot quantity") }
        self.lot = lot
        self.quantity = quantity
    }
}
public struct CostBasisDisposal: Hashable, Sendable {
    public let trade: Trade
    public let previousInventory: CostBasisInventory
    public let policy: CostBasisPolicy
    public let inventory: CostBasisInventory
    public let allocations: [SpecificLotQuantity]
    public let disposedBasis: ExactQuantity?
    public let netProceeds: ExactQuantity
    public let realizedGain: ExactQuantity?
}
