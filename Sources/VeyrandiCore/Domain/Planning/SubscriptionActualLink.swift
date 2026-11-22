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

extension SubscriptionPlan {
    public func acceptsCharge(_ part: EventComponent) -> Bool {
        part.metadata.state.hasFinancialEffect && [.expense, .fee, .refund].contains(part.purpose)
            && (subscription.counterparty == nil || subscription.counterparty == part.counterparty)
    }

    /// Corrections and Trash can make an old link unavailable while its identity stays in the plan.
    public func effectiveActualLinks(in book: LedgerBook) -> [SubscriptionActualLink] {
        guard subscription.metadata.state.hasFinancialEffect, !actualLinks.isEmpty else { return [] }
        let parts = Dictionary(
            uniqueKeysWithValues: book.events
                .filter { $0.metadata.state.hasFinancialEffect }.flatMap(\.components).map { ($0.id, $0) })
        return actualLinks.filter { link in
            guard link.metadata.state.hasFinancialEffect, let part = parts[link.actual.id] else { return false }
            return acceptsCharge(part) && link.share.currency == part.amount.currency
                && link.share.amount <= part.amount.amount
        }
    }
}
