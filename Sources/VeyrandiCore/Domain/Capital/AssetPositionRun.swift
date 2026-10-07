public enum CorporateBasisTreatment: Hashable, Sendable {
    case preserve, fraction(ExactDecimal), replacement(ExactQuantity?), unknown
}

public struct AssetPositionInput: Hashable, Sendable {
    public let position: AssetPosition
    /// The asset of the position. Its quantity precision bounds every quantity of the holding.
    public let asset: Asset
    public let movements: [AssetMovement]
    public let actions: [CorporateAction]
    public let movementCosts: [EntityID<AssetMovement>: ExactQuantity]
    public let basisTreatments: [EntityID<CorporateAction>: CorporateBasisTreatment]
    public let adjustmentCosts: [EntityID<CorporateAction>: Money]
    /// The cash events that movements name and the account units of their cash movements.
    public let events: [LedgerEvent]
    public let accountUnits: [AccountUnit]
    public init(
        position: AssetPosition, asset: Asset, movements: [AssetMovement] = [], actions: [CorporateAction] = [],
        adjustmentCosts: [EntityID<CorporateAction>: Money] = [:],
        movementCosts: [EntityID<AssetMovement>: ExactQuantity] = [:],
        basisTreatments: [EntityID<CorporateAction>: CorporateBasisTreatment] = [:],
        events: [LedgerEvent] = [], accountUnits: [AccountUnit] = []
    ) {
        self.position = position
        self.asset = asset
        self.movements = movements
        self.actions = actions
        self.adjustmentCosts = adjustmentCosts
        self.movementCosts = movementCosts
        self.basisTreatments = basisTreatments
        self.events = events
        self.accountUnits = accountUnits
    }
}

/// A distribution paid on one date: quantity held at the start of the day times ownership times the per-unit amount.
public struct HoldingDistribution: Hashable, Sendable {
    public let date: FinancialDate
    public let value: ExactQuantity
    public init(date: FinancialDate, value: ExactQuantity) {
        self.date = date
        self.value = value
    }
}

public struct AssetHolding: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let input: AssetPositionInput
    public let asOf: FinancialDate
    public var position: ScopedReference<AssetPosition> {
        ScopedReference(spaceID: input.position.metadata.spaceID, id: input.position.id)
    }
    public let asset: ScopedReference<Asset>
    public let quantity: ExactDecimal
    public let ownership: ExactDecimal
    /// The basis at `asOf`, after movements and corporate actions. The anchor basis is `input.position.basis.cost`.
    public let currentBasis: ExactQuantity?
    public let distributions: [HoldingDistribution]
}

public enum AssetPositionRun {
    public static func evaluate(
        _ input: AssetPositionInput, context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<AssetHolding> {
        try context.requireCurrent(currentBasis)
        try input.position.metadata.require(spaceID: context.basis.spaceID)
        try input.asset.metadata.require(spaceID: context.basis.spaceID)
        guard input.asset.id == input.position.asset.id else {
            throw DomainValidationError.invalidValue("holding asset")
        }
        try CapitalArithmetic.scoped(input.movements, space: context.basis.spaceID)
        try CapitalArithmetic.scoped(input.actions, space: context.basis.spaceID)
        try CapitalArithmetic.scoped(input.events, space: context.basis.spaceID)
        try CapitalArithmetic.scoped(input.accountUnits, space: context.basis.spaceID)
        try input.requireSideInputKeys()
        try requireSuppliedCosts(input)
        let captured = try context.capturing(input.capturedRecords())
        guard input.position.basis.asOf <= context.cutoff else {
            throw DomainValidationError.outOfRange("holding opening date")
        }
        for movement in input.movements where movement.metadata.state.hasFinancialEffect {
            guard movement.position.id == input.position.id, movement.definition.date > input.position.basis.asOf else {
                throw DomainValidationError.invalidValue("holding movement owner or date")
            }
        }
        try CapitalCashLink.validate(input)
        try input.asset.definition.requireQuantity(input.position.basis.quantity)
        guard input.position.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: captured, formula: "asset-holding", value: nil,
                gaps: ["inactive position"])
        }
        var state = AssetHoldingState(input: input, context: captured)
        try state.reduce(to: context.cutoff)
        return try FinancialCalculationResult(
            context: captured, formula: "asset-holding", value: state.value,
            gaps: state.gaps)
    }

    /// Supplied movement and adjustment costs are non-negative money in the one cost currency of the position.
    private static func requireSuppliedCosts(_ input: AssetPositionInput) throws {
        var currencies = Set(input.position.basis.cost.map { [$0.currency] } ?? [])
        for cost in input.movementCosts.values {
            guard case .money(let currency) = cost.unit else {
                throw DomainValidationError.invalidValue("movement basis")
            }
            guard !cost.value.isNegative else { throw DomainValidationError.outOfRange("movement basis") }
            currencies.insert(currency)
        }
        for cost in input.adjustmentCosts.values {
            try PlanningValidation.nonnegative(cost)
            currencies.insert(cost.currency)
        }
        guard currencies.count <= 1 else { throw DomainValidationError.currencyMismatch }
    }
}
