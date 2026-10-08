public enum BusinessPurpose: String, Hashable, Sendable { case income, expense, assetPurchase, reimbursement }

public struct BusinessAllocation: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BusinessAllocation"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let component: ScopedReference<EventComponent>
    public let client: ScopedReference<Counterparty>?
    public let definition: BusinessAllocationDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, component: ScopedReference<EventComponent>,
        client: ScopedReference<Counterparty>? = nil, definition: BusinessAllocationDefinition
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        try client?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.component = component
        self.client = client
        self.definition = definition
    }
}

public struct BusinessAllocationDefinition: Hashable, Sendable {
    public let purpose: BusinessPurpose
    public let share: Money
    public let label: String?

    public init(purpose: BusinessPurpose, share: Money, label: String? = nil) throws {
        try share.requirePositive()
        try share.requireEntryPrecision()
        self.purpose = purpose
        self.share = share
        self.label = label
    }
}

public enum ManualTaxMethod: Hashable, Sendable { case rate(ExactDecimal), fixed(Money) }

public struct ManualTaxRule: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ManualTaxRule"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let effective: FinancialDateRange
    public let method: ManualTaxMethod

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        effective: FinancialDateRange, method: ManualTaxMethod
    ) throws {
        try PlanningValidation.name(name)
        switch method {
        case .rate(let value): try PlanningValidation.fraction(value)
        case .fixed(let money):
            try PlanningValidation.nonnegative(money)
            try money.requireEntryPrecision()
        }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.effective = effective
        self.method = method
    }
}
