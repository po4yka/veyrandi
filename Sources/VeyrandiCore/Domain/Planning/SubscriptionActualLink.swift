public struct SubscriptionActualLink: DomainEntity, Hashable, Sendable {
    public static let stableTag = "SubscriptionActualLink"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let subscription: ScopedReference<Subscription>
    public let actual: ScopedReference<EventComponent>
    public let share: Money
    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        subscription: ScopedReference<Subscription>, actual: ScopedReference<EventComponent>, share: Money
    ) throws {
        try subscription.require(spaceID: metadata.spaceID)
        try actual.require(spaceID: metadata.spaceID)
        try share.requirePositive()
        self.id = id
        self.metadata = metadata
        self.subscription = subscription
        self.actual = actual
        self.share = share
    }
}
