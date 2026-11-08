public enum AssetKind: String, Hashable, Sendable { case share, fund, bond, crypto, property, vehicle, other }
public enum CostBasisPolicy: String, Hashable, Sendable { case fifo, average, selectedLots }
public enum ReturnMethod: String, Hashable, Sendable { case timeWeighted, moneyWeighted }

public struct AssetDefinition: Hashable, Sendable {
    public let name: String
    public let kind: AssetKind
    public let symbol: String?
    public let unitName: String
    public let quantityPrecision: Int

    public init(name: String, kind: AssetKind, symbol: String? = nil, unitName: String, quantityPrecision: Int) throws {
        try PlanningValidation.name(name)
        try PlanningValidation.name(unitName)
        guard (0...38).contains(quantityPrecision) else { throw DomainValidationError.outOfRange("asset precision") }
        self.name = name
        self.kind = kind
        self.symbol = symbol
        self.unitName = unitName
        self.quantityPrecision = quantityPrecision
    }

    /// A quantity of this asset has at most `quantityPrecision` decimal places.
    public func requireQuantity(_ quantity: ExactDecimal) throws {
        guard try quantity.rounded(scale: quantityPrecision) == quantity else {
            throw DomainValidationError.outOfRange("asset quantity precision")
        }
    }
}

public struct Asset: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Asset"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: AssetDefinition

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: AssetDefinition) {
        self.id = id
        self.metadata = metadata
        self.definition = definition
    }
}

public struct PositionBasis: Hashable, Sendable {
    public let quantity: ExactDecimal
    public let ownership: ExactDecimal
    public let cost: Money?
    public let asOf: FinancialDate
    public let costPolicy: CostBasisPolicy

    public init(
        quantity: ExactDecimal, ownership: ExactDecimal = .one, cost: Money? = nil, asOf: FinancialDate,
        costPolicy: CostBasisPolicy = .fifo
    ) throws {
        guard !quantity.isNegative else { throw DomainValidationError.outOfRange("position quantity") }
        try PlanningValidation.fraction(ownership)
        if let cost { try PlanningValidation.nonnegative(cost) }
        self.quantity = quantity
        self.ownership = ownership
        self.cost = cost
        self.asOf = asOf
        self.costPolicy = costPolicy
    }
}

public struct AssetPosition: DomainEntity, Hashable, Sendable {
    public static let stableTag = "AssetPosition"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let asset: ScopedReference<Asset>
    public let account: ScopedReference<Account>?
    public let basis: PositionBasis
    /// False when the person leaves the holding out of net worth. Its records and cash stay as entered.
    public let includedInNetWorth: Bool
    /// An optional photo in the attachment store. It states no value.
    public let image: ScopedReference<Attachment>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, asset: ScopedReference<Asset>,
        account: ScopedReference<Account>? = nil, basis: PositionBasis, includedInNetWorth: Bool = true,
        image: ScopedReference<Attachment>? = nil
    ) throws {
        try asset.require(spaceID: metadata.spaceID)
        try account?.require(spaceID: metadata.spaceID)
        try image?.require(spaceID: metadata.spaceID)
        self.image = image
        self.id = id
        self.metadata = metadata
        self.asset = asset
        self.account = account
        self.basis = basis
        self.includedInNetWorth = includedInNetWorth
    }
}

public enum AssetMovementKind: String, Hashable, Sendable {
    case acquisition, disposal, transferIn, transferOut
}

extension AssetMovementKind {
    var isIncrease: Bool { self == .acquisition || self == .transferIn }
}

public struct AssetMovementDefinition: Hashable, Sendable {
    public let kind: AssetMovementKind
    public let quantity: ExactDecimal
    public let date: FinancialDate
    public let cashEvent: ScopedReference<LedgerEvent>?

    public init(
        kind: AssetMovementKind, quantity: ExactDecimal, date: FinancialDate,
        cashEvent: ScopedReference<LedgerEvent>? = nil
    ) throws {
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("asset movement quantity") }
        self.kind = kind
        self.quantity = quantity
        self.date = date
        self.cashEvent = cashEvent
    }
}

public struct AssetMovement: DomainEntity, Hashable, Sendable {
    public static let stableTag = "AssetMovement"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let position: ScopedReference<AssetPosition>
    public let definition: AssetMovementDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, position: ScopedReference<AssetPosition>,
        definition: AssetMovementDefinition
    ) throws {
        try position.require(spaceID: metadata.spaceID)
        try definition.cashEvent?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.position = position
        self.definition = definition
    }
}

public enum TradeSide: String, Hashable, Sendable { case buy, sell }

public struct TradeTerms: Hashable, Sendable {
    public let side: TradeSide
    public let quantity: ExactDecimal
    public let gross: Money
    public let fees: Money
    public let date: FinancialDate

    public init(side: TradeSide, quantity: ExactDecimal, gross: Money, fees: Money, date: FinancialDate) throws {
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("trade quantity") }
        try gross.requirePositive()
        try PlanningValidation.nonnegative(fees)
        guard gross.currency == fees.currency else { throw DomainValidationError.currencyMismatch }
        self.side = side
        self.quantity = quantity
        self.gross = gross
        self.fees = fees
        self.date = date
    }
}

public struct Trade: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Trade"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let position: ScopedReference<AssetPosition>
    public let cashEvent: ScopedReference<LedgerEvent>
    public let terms: TradeTerms

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, position: ScopedReference<AssetPosition>,
        cashEvent: ScopedReference<LedgerEvent>, terms: TradeTerms
    ) throws {
        try position.require(spaceID: metadata.spaceID)
        try cashEvent.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.position = position
        self.cashEvent = cashEvent
        self.terms = terms
    }
}
