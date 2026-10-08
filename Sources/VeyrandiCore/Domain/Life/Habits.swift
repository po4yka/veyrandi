public struct HabitRule: DomainEntity, Hashable, Sendable {
    public static let stableTag = "HabitRule"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let recurrence: ScopedReference<RecurrenceRule>
    public let baselineCost: Money?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        recurrence: ScopedReference<RecurrenceRule>, baselineCost: Money? = nil
    ) throws {
        try PlanningValidation.name(name)
        try recurrence.require(spaceID: metadata.spaceID)
        if let baselineCost { try PlanningValidation.nonnegative(baselineCost) }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.recurrence = recurrence
        self.baselineCost = baselineCost
    }
}

public enum HabitOutcome: Hashable, Sendable {
    case unknown
    case avoided(estimatedCost: Money?)
    case consumed(actual: ScopedReference<LedgerEvent>?)
}

public struct HabitOccurrence: DomainEntity, Hashable, Sendable {
    public static let stableTag = "HabitOccurrence"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let rule: ScopedReference<HabitRule>
    public let slot: FinancialDate
    public let outcome: HabitOutcome

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, rule: ScopedReference<HabitRule>,
        slot: FinancialDate, outcome: HabitOutcome
    ) throws {
        try rule.require(spaceID: metadata.spaceID)
        switch outcome {
        case .unknown: break
        case .avoided(let money): if let money { try PlanningValidation.nonnegative(money) }
        case .consumed(let actual): try actual?.require(spaceID: metadata.spaceID)
        }
        self.id = id
        self.metadata = metadata
        self.rule = rule
        self.slot = slot
        self.outcome = outcome
    }
}
