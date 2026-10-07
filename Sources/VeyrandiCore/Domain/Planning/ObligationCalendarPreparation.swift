public struct CalendarPreparationIDs: Hashable, Sendable {
    public let occurrence: EntityID<Occurrence>
    public let obligation: EntityID<Obligation>
    public let draft: EntityID<Draft>

    public init(occurrence: EntityID<Occurrence>, obligation: EntityID<Obligation>, draft: EntityID<Draft>) {
        self.occurrence = occurrence
        self.obligation = obligation
        self.draft = draft
    }
}

public enum CalendarPreparation: Hashable, Sendable {
    case existing(Occurrence)
    case prepared(Occurrence, Obligation, Draft)
}

public struct CalendarPreparationRequest: Hashable, Sendable {
    public let slot: CalendarSlot
    public let terms: ObligationTerms
    /// The metadata of the new obligation and draft. It must be at the initial revision.
    public let metadata: RecordMetadata
    public let candidate: DraftCandidate
    public let identities: CalendarPreparationIDs
    /// The revision of the occurrence that the caller read. It is required when the slot has an occurrence.
    public let expectedOccurrenceRevision: Revision?

    public init(
        slot: CalendarSlot, terms: ObligationTerms, metadata: RecordMetadata, candidate: DraftCandidate,
        identities: CalendarPreparationIDs, expectedOccurrenceRevision: Revision? = nil
    ) {
        self.expectedOccurrenceRevision = expectedOccurrenceRevision
        self.slot = slot
        self.terms = terms
        self.metadata = metadata
        self.candidate = candidate
        self.identities = identities
    }
}

extension ObligationCalendar {
    public static func prepare(
        _ request: CalendarPreparationRequest, existing: [Occurrence], retryFailed: Bool = false
    ) throws -> CalendarPreparation {
        let slot = request.slot
        let terms = request.terms
        let metadata = request.metadata
        let candidate = request.candidate
        let identities = request.identities
        try slot.key.rule.require(spaceID: metadata.spaceID)
        try Occurrence.validateUniqueSlots(existing)
        for occurrence in existing { try occurrence.metadata.require(spaceID: metadata.spaceID) }
        let previous = try matchingOccurrence(of: slot, in: existing)
        if case .existing = slot.state, previous == nil {
            throw DomainValidationError.missingReference("captured occurrence")
        }
        if let previous {
            switch previous.outcome {
            case .pending: break
            case .failed:
                guard retryFailed else { return .existing(previous) }
            default: return .existing(previous)
            }
        }
        let preparable = canPrepare(slot.state, retryFailed: retryFailed)
        guard preparable, metadata.state.isActive, previous?.metadata.state.isActive ?? true else {
            throw DomainValidationError.invalidState("unavailable occurrence")
        }
        guard slot.amountOverride == nil || slot.amountOverride == terms.due,
            terms.dueDate == slot.dueDate, candidate.amount == terms.due,
            candidate.dates?.financialDate == slot.dueDate,
            candidate.purpose == (terms.direction == .payable ? .expense : .income)
        else { throw DomainValidationError.invalidValue("calendar preparation basis") }
        guard metadata.revision == .initial else { throw DomainValidationError.invalidValue("new record revision") }
        let occurrenceMetadata = try preparedMetadata(
            metadata: metadata, previous: previous, expectedRevision: request.expectedOccurrenceRevision)
        let obligation = try Obligation(id: identities.obligation, metadata: metadata, terms: terms)
        let draft = try Draft(id: identities.draft, metadata: metadata, candidate: candidate)
        let occurrence = try Occurrence(
            id: previous?.id ?? identities.occurrence, metadata: occurrenceMetadata, key: slot.key,
            outcome: .prepared(
                obligation: ScopedReference(spaceID: metadata.spaceID, id: obligation.id),
                draft: ScopedReference(spaceID: metadata.spaceID, id: draft.id)))
        return .prepared(occurrence, obligation, draft)
    }
    /// The effective occurrence of the slot. A slot whose only record is trashed cannot be prepared again.
    static func matchingOccurrence(of slot: CalendarSlot, in existing: [Occurrence]) throws -> Occurrence? {
        let matches = existing.filter { $0.key.rule == slot.key.rule && $0.key.slot == slot.key.slot }
        let effective = matches.filter { $0.metadata.state.hasFinancialEffect }
        guard effective.count <= 1 else { throw DomainValidationError.duplicateIdentity }
        guard !effective.isEmpty || matches.isEmpty else {
            throw DomainValidationError.invalidState("unavailable occurrence")
        }
        return effective.first
    }

    static func canPrepare(_ state: CalendarSlotState, retryFailed: Bool) -> Bool {
        switch state {
        case .planned, .existing(.pending): return true
        case .existing(.failed): return retryFailed
        default: return false
        }
    }

    static func preparedMetadata(
        metadata: RecordMetadata, previous: Occurrence?, expectedRevision: Revision?
    ) throws -> RecordMetadata {
        guard let previous else { return metadata }
        guard expectedRevision == previous.metadata.revision else { throw DomainValidationError.conflict }
        guard metadata.updatedAt >= previous.metadata.updatedAt else { throw DomainValidationError.conflict }
        return try RecordMetadata(
            spaceID: metadata.spaceID, revision: previous.metadata.revision.advanced(),
            createdAt: previous.metadata.createdAt, updatedAt: metadata.updatedAt)
    }

}
