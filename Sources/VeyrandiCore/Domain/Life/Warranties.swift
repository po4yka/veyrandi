public struct OwnedItemDefinition: Hashable, Sendable {
    public let name: String
    public let quantity: ExactDecimal
    public let purchase: ScopedReference<EventComponent>?
    public let assetPosition: ScopedReference<AssetPosition>?
    public let acquired: FinancialDate?

    public init(
        name: String, quantity: ExactDecimal = .one, purchase: ScopedReference<EventComponent>? = nil,
        assetPosition: ScopedReference<AssetPosition>? = nil, acquired: FinancialDate? = nil
    ) throws {
        try PlanningValidation.name(name)
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("owned item quantity") }
        self.name = name
        self.quantity = quantity
        self.purchase = purchase
        self.assetPosition = assetPosition
        self.acquired = acquired
    }
}

public struct OwnedItem: DomainEntity, Hashable, Sendable {
    public static let stableTag = "OwnedItem"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: OwnedItemDefinition

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: OwnedItemDefinition) throws {
        try definition.purchase?.require(spaceID: metadata.spaceID)
        try definition.assetPosition?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.definition = definition
    }
}

public struct WarrantyCoverage: Hashable, Sendable {
    public let starts: FinancialDate
    public let expires: FinancialDate?
    public let conditions: String
    public let documents: [ScopedReference<Attachment>]

    public init(
        starts: FinancialDate, expires: FinancialDate? = nil, conditions: String,
        documents: [ScopedReference<Attachment>] = []
    ) throws {
        guard expires.map({ $0 >= starts }) ?? true else { throw DomainValidationError.outOfRange("warranty expiry") }
        try PlanningValidation.name(conditions)
        try PlanningValidation.unique(documents)
        self.starts = starts
        self.expires = expires
        self.conditions = conditions
        self.documents = documents
    }
}

public struct WarrantyTerms: DomainEntity, Hashable, Sendable {
    public static let stableTag = "WarrantyTerms"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let item: ScopedReference<OwnedItem>
    public let coverage: WarrantyCoverage

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, item: ScopedReference<OwnedItem>,
        coverage: WarrantyCoverage
    ) throws {
        try item.require(spaceID: metadata.spaceID)
        for reference in coverage.documents { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.item = item
        self.coverage = coverage
    }
}
