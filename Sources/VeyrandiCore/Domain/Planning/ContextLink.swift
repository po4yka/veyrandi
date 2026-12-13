public enum ContextTarget: Hashable, Sendable {
    case event(ScopedReference<LedgerEvent>)
    case plan(ScopedReference<PlannedSpending>)
    case obligation(ScopedReference<Obligation>)
    case place(ScopedReference<Place>)

    func require(spaceID: SpaceID) throws {
        switch self {
        case .event(let reference): try reference.require(spaceID: spaceID)
        case .plan(let reference): try reference.require(spaceID: spaceID)
        case .obligation(let reference): try reference.require(spaceID: spaceID)
        case .place(let reference): try reference.require(spaceID: spaceID)
        }
    }
}

public enum ContextAttribution: Hashable, Sendable { case fullReference, apportioned(Money) }

public struct ContextLink: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ContextLink"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let context: ScopedReference<Context>
    public let target: ContextTarget
    public let attribution: ContextAttribution

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, context: ScopedReference<Context>,
        target: ContextTarget, attribution: ContextAttribution = .fullReference
    ) throws {
        try context.require(spaceID: metadata.spaceID)
        try target.require(spaceID: metadata.spaceID)
        if case .apportioned(let amount) = attribution { try DomainValidation.nonnegative(amount) }
        self.id = id
        self.metadata = metadata
        self.context = context
        self.target = target
        self.attribution = attribution
    }

    public static func validateFullyApportioned(_ links: [Self], available: Money) throws {
        try DomainValidation.unique(links.map(\.id))
        let target = links.first?.target
        var amounts: [Money] = []
        var contexts: [ScopedReference<Context>] = []
        for link in links {
            guard link.target == target, case .apportioned(let amount) = link.attribution else {
                throw DomainValidationError.invalidValue("apportioned context basis")
            }
            if link.metadata.state.hasFinancialEffect {
                amounts.append(amount)
                contexts.append(link.context)
            }
        }
        try DomainValidation.unique(contexts)
        let total = try DomainValidation.total(amounts, currency: available.currency)
        guard total == available else { throw DomainValidationError.invalidValue("context shares total") }
    }
}
