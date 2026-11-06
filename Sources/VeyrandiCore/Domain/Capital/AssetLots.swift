public struct LotBasis: Hashable, Sendable {
    public let acquired: FinancialDate
    public let quantity: ExactDecimal
    public let cost: Money?

    public init(acquired: FinancialDate, quantity: ExactDecimal, cost: Money? = nil) throws {
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("lot quantity") }
        if let cost { try PlanningValidation.nonnegative(cost) }
        self.acquired = acquired
        self.quantity = quantity
        self.cost = cost
    }
}

public struct CostLot: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CostLot"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let position: ScopedReference<AssetPosition>
    public let basis: LotBasis

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, position: ScopedReference<AssetPosition>,
        basis: LotBasis
    ) throws {
        try position.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.position = position
        self.basis = basis
    }

    public func remainingQuantity(after disposals: [LotDisposal]) throws -> ExactDecimal {
        try PlanningValidation.unique(disposals.map(\.id))
        var used = ExactDecimal.zero
        for disposal in disposals {
            try disposal.metadata.require(spaceID: metadata.spaceID)
            guard disposal.lot.id == id else { throw DomainValidationError.missingReference("cost lot") }
            if disposal.metadata.state.hasFinancialEffect { used = try used.adding(disposal.quantity) }
        }
        let remaining = try basis.quantity.subtracting(used)
        guard !remaining.isNegative else { throw DomainValidationError.outOfRange("lot disposal quantity") }
        return remaining
    }
}

public struct LotDisposal: DomainEntity, Hashable, Sendable {
    public static let stableTag = "LotDisposal"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let lot: ScopedReference<CostLot>
    public let trade: ScopedReference<Trade>
    public let quantity: ExactDecimal

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata,
        lot: ScopedReference<CostLot>, trade: ScopedReference<Trade>, quantity: ExactDecimal
    ) throws {
        try lot.require(spaceID: metadata.spaceID)
        try trade.require(spaceID: metadata.spaceID)
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("disposal quantity") }
        self.id = id
        self.metadata = metadata
        self.lot = lot
        self.trade = trade
        self.quantity = quantity
    }
}

public enum CorporateActionKind: Hashable, Sendable {
    case split(ratio: ExactDecimal)
    case distribution(perUnit: Money)
    case conversion(target: ScopedReference<Asset>, ratio: ExactDecimal)
    case quantityAdjustment(position: ScopedReference<AssetPosition>, increase: Bool, quantity: ExactDecimal)
    /// The exact cash one position received. The amount is what the owner received, so ownership does not scale it.
    case positionDistribution(
        position: ScopedReference<AssetPosition>, amount: Money, cashEvent: ScopedReference<LedgerEvent>)
}

extension CorporateActionKind {
    /// Actions that change the held quantity do not commute, so two of them on one date have no defined order.
    var changesQuantity: Bool {
        switch self {
        case .distribution, .positionDistribution: false
        case .split, .conversion, .quantityAdjustment: true
        }
    }
}

public struct CorporateAction: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CorporateAction"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let asset: ScopedReference<Asset>
    public let date: FinancialDate
    public let kind: CorporateActionKind

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, asset: ScopedReference<Asset>,
        date: FinancialDate, kind: CorporateActionKind
    ) throws {
        try asset.require(spaceID: metadata.spaceID)
        switch kind {
        case .split(let ratio):
            guard ratio.isPositive else { throw DomainValidationError.outOfRange("corporate action quantity") }
        case .quantityAdjustment(let position, _, let quantity):
            try position.require(spaceID: metadata.spaceID)
            guard quantity.isPositive else { throw DomainValidationError.outOfRange("corporate action quantity") }
        case .distribution(let perUnit): try PlanningValidation.nonnegative(perUnit)
        case .positionDistribution(let position, let amount, let event):
            try position.require(spaceID: metadata.spaceID)
            try event.require(spaceID: metadata.spaceID)
            try PlanningValidation.nonnegative(amount)
            guard !amount.isZero else { throw DomainValidationError.outOfRange("distribution amount") }
        case .conversion(let target, let ratio):
            try target.require(spaceID: metadata.spaceID)
            guard ratio.isPositive else { throw DomainValidationError.outOfRange("conversion ratio") }
        }
        self.id = id
        self.metadata = metadata
        self.asset = asset
        self.date = date
        self.kind = kind
    }
}

extension CorporateAction {
    /// A quantity adjustment and a received distribution name one position. Every other action applies to all
    /// positions of its asset.
    public func applies(to position: ScopedReference<AssetPosition>) -> Bool {
        switch kind {
        case .quantityAdjustment(let named, _, _), .positionDistribution(let named, _, _): named == position
        case .split, .distribution, .conversion: true
        }
    }
}
