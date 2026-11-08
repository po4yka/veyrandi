public struct Subscription: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Subscription"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let recurrence: ScopedReference<RecurrenceRule>
    public let counterparty: ScopedReference<Counterparty>?
    public let profile: SubscriptionProfile

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        recurrence: ScopedReference<RecurrenceRule>, counterparty: ScopedReference<Counterparty>? = nil,
        profile: SubscriptionProfile = .empty
    ) throws {
        try PlanningValidation.name(name)
        try recurrence.require(spaceID: metadata.spaceID)
        try counterparty?.require(spaceID: metadata.spaceID)
        try profile.paymentAccount?.require(spaceID: metadata.spaceID)
        try profile.category?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.name = name
        self.recurrence = recurrence
        self.counterparty = counterparty
        self.profile = profile
    }
}

public struct SubscriptionTerms: DomainEntity, Hashable, Sendable {
    public static let stableTag = "SubscriptionTerms"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let subscription: ScopedReference<Subscription>
    public let effective: FinancialDateRange
    public let currency: Currency
    public let charge: EstimateRange

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, subscription: ScopedReference<Subscription>,
        effective: FinancialDateRange, currency: Currency, charge: EstimateRange
    ) throws {
        try subscription.require(spaceID: metadata.spaceID)
        for money in [charge.low, charge.target, charge.high].compactMap({ $0 }) {
            try money.require(currency: currency)
        }
        self.id = id
        self.metadata = metadata
        self.subscription = subscription
        self.effective = effective
        self.currency = currency
        self.charge = charge
    }
}

public enum ServiceIntervalKind: String, Hashable, Sendable { case trial, prepaid, active, grace }

public struct ServiceInterval: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ServiceInterval"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let subscription: ScopedReference<Subscription>
    public let dates: FinancialDateRange
    public let kind: ServiceIntervalKind

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, subscription: ScopedReference<Subscription>,
        dates: FinancialDateRange, kind: ServiceIntervalKind
    ) throws {
        try subscription.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.subscription = subscription
        self.dates = dates
        self.kind = kind
    }
}
