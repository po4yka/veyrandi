public struct ShoppingList: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ShoppingList"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let items: [ScopedReference<ShoppingItem>]
    public let checkout: ScopedReference<LedgerEvent>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        items: [ScopedReference<ShoppingItem>] = [], checkout: ScopedReference<LedgerEvent>? = nil
    ) throws {
        try PlanningValidation.name(name)
        try PlanningValidation.unique(items)
        for reference in items { try reference.require(spaceID: metadata.spaceID) }
        try checkout?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.name = name
        self.items = items
        self.checkout = checkout
    }
}

public struct ShoppingPricing: Hashable, Sendable {
    public let quantity: ExactDecimal
    public let unitName: String
    public let unitPrice: Money?
    public let discount: Money?
    public let userTaxRate: ExactDecimal?

    public init(
        quantity: ExactDecimal, unitName: String, unitPrice: Money? = nil, discount: Money? = nil,
        userTaxRate: ExactDecimal? = nil
    ) throws {
        guard quantity.isPositive else { throw DomainValidationError.outOfRange("shopping quantity") }
        try PlanningValidation.name(unitName)
        if let unitPrice { try PlanningValidation.nonnegative(unitPrice) }
        if let discount { try PlanningValidation.nonnegative(discount) }
        if let unitPrice, let discount {
            guard unitPrice.currency == discount.currency else { throw DomainValidationError.currencyMismatch }
            let gross = try unitPrice.multiplied(by: quantity)
            guard discount.amount <= gross.amount else { throw DomainValidationError.outOfRange("shopping discount") }
        }
        if let userTaxRate { try PlanningValidation.fraction(userTaxRate) }
        self.quantity = quantity
        self.unitName = unitName
        self.unitPrice = unitPrice
        self.discount = discount
        self.userTaxRate = userTaxRate
    }
}

public struct ShoppingItemDefinition: Hashable, Sendable {
    public let name: String
    public let pricing: ShoppingPricing
    public let checked: Bool

    public init(name: String, pricing: ShoppingPricing, checked: Bool = false) throws {
        try PlanningValidation.name(name)
        self.name = name
        self.pricing = pricing
        self.checked = checked
    }
}

public struct ShoppingItem: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ShoppingItem"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let list: ScopedReference<ShoppingList>
    public let definition: ShoppingItemDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, list: ScopedReference<ShoppingList>,
        definition: ShoppingItemDefinition
    ) throws {
        try list.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.list = list
        self.definition = definition
    }
}
