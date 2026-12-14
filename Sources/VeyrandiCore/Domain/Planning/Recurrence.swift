public enum OccurrenceOutcome: Hashable, Sendable {
    case pending
    case skipped
    case obligation(ScopedReference<Obligation>)
    case actual(ScopedReference<LedgerEvent>)
    case draft(ScopedReference<Draft>)
    case prepared(obligation: ScopedReference<Obligation>, draft: ScopedReference<Draft>)
    case failed(reason: String)
}

public struct Occurrence: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Occurrence"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let key: OccurrenceKey
    public let outcome: OccurrenceOutcome

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, key: OccurrenceKey,
        outcome: OccurrenceOutcome = .pending
    ) throws {
        try key.rule.require(spaceID: metadata.spaceID)
        try key.terms.require(spaceID: metadata.spaceID)
        switch outcome {
        case .pending, .skipped: break
        case .obligation(let ref): try ref.require(spaceID: metadata.spaceID)
        case .actual(let ref): try ref.require(spaceID: metadata.spaceID)
        case .draft(let ref): try ref.require(spaceID: metadata.spaceID)
        case .prepared(let obligation, let draft):
            try obligation.require(spaceID: metadata.spaceID)
            try draft.require(spaceID: metadata.spaceID)
        case .failed(let reason): try DomainValidation.name(reason)
        }
        self.id = id
        self.metadata = metadata
        self.key = key
        self.outcome = outcome
    }

    public static func validateUniqueKeys(_ occurrences: [Self]) throws {
        try DomainValidation.unique(occurrences.map(\.id))
        try DomainValidation.unique(occurrences.map(\.key))
    }

    public static func validateUniqueSlots(_ occurrences: [Self]) throws {
        struct Slot: Hashable {
            let rule: ScopedReference<RecurrenceRule>
            let slot: FinancialDate
        }
        let effective = occurrences.filter { $0.metadata.state.hasFinancialEffect }
        try DomainValidation.unique(effective.map { Slot(rule: $0.key.rule, slot: $0.key.slot) })
    }

}
