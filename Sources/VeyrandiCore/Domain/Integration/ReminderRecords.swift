import Foundation

public enum ReminderSchedule: Hashable, Sendable {
    case day(FinancialDate, timeZoneID: String)
    case recurrence(ScopedReference<RecurrenceRule>)

    public func require(spaceID: SpaceID) throws {
        switch self {
        case .day(_, let timeZoneID):
            try IntegrationValidation.requireTimeZone(timeZoneID, field: "reminder time zone")
        case .recurrence(let reference): try reference.require(spaceID: spaceID)
        }
    }
}

/// The closed set of things a reminder can be about. The per-topic opt-in belongs to the settings feature.
public enum ReminderTopic: Hashable, Sendable, CaseIterable {
    case obligation, subscription, plan, warranty

    /// Pairing table: the record types a reminder of this topic may point at.
    internal func allows(_ target: EntityPointer) -> Bool {
        switch self {
        case .obligation: return target.isTarget(Obligation.self) || target.isTarget(Occurrence.self)
        case .subscription: return target.isTarget(Subscription.self) || target.isTarget(SubscriptionTerms.self)
        case .plan:
            return target.isTarget(PlannedSpending.self) || target.isTarget(Milestone.self)
                || target.isTarget(PaymentStage.self)
        case .warranty: return target.isTarget(OwnedItem.self) || target.isTarget(WarrantyTerms.self)
        }
    }
}

public struct ReminderDefinition: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let topic: ReminderTopic
    public let target: EntityPointer
    public let schedule: ReminderSchedule
    public let enabled: Bool

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, topic: ReminderTopic, target: EntityPointer,
        schedule: ReminderSchedule, enabled: Bool = true
    ) throws {
        try target.require(spaceID: metadata.spaceID)
        guard topic.allows(target) else { throw DomainValidationError.invalidValue("reminder target") }
        try schedule.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.topic = topic
        self.target = target
        self.schedule = schedule
        self.enabled = enabled
    }
}

public enum ReminderDeliveryState: Hashable, Sendable {
    case scheduled, generated, notified, missed, blocked, unknown

    /// Allowed moves: scheduled to generated, notified, missed or blocked; generated to notified, missed or
    /// blocked; blocked back to scheduled; unknown to any state. Notified and missed are final.
    public func canTransition(to next: Self) -> Bool {
        switch self {
        case .scheduled: return [.generated, .notified, .missed, .blocked].contains(next)
        case .generated: return [.notified, .missed, .blocked].contains(next)
        case .blocked: return next == .scheduled
        case .unknown: return true
        case .notified, .missed: return false
        }
    }
}

public struct ReminderDelivery: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let reminder: ScopedReference<ReminderDefinition>
    public let state: ReminderDeliveryState
    public let deliveredAt: Date?

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, reminder: ScopedReference<ReminderDefinition>,
        state: ReminderDeliveryState, deliveredAt: Date? = nil
    ) throws {
        try reminder.require(spaceID: metadata.spaceID)
        if let deliveredAt {
            try IntegrationValidation.requireFinite(deliveredAt, field: "reminder delivery instant")
        }
        guard (state == .notified) == (deliveredAt != nil) else {
            throw DomainValidationError.invalidState("reminder delivery evidence")
        }
        self.id = id
        self.metadata = metadata
        self.reminder = reminder
        self.state = state
        self.deliveredAt = deliveredAt
    }

    /// Checks the delivery against the definition it answers: same definition and space, and an enabled definition
    /// unless the delivery is blocked.
    public func validate(definition: ReminderDefinition) throws {
        try reminder.require(spaceID: definition.metadata.spaceID)
        guard reminder.id == definition.id else {
            throw DomainValidationError.missingReference("reminder definition")
        }
        guard definition.enabled || state == .blocked else {
            throw DomainValidationError.invalidState("reminder definition disabled")
        }
    }

    /// Returns the delivery in the next state with an advanced revision, or throws when the move is not allowed.
    public func advancing(to next: ReminderDeliveryState, deliveredAt: Date? = nil) throws -> Self {
        guard state.canTransition(to: next) else {
            throw DomainValidationError.invalidState("reminder delivery transition")
        }
        let advanced = try RecordMetadata(
            spaceID: metadata.spaceID, revision: metadata.revision.advanced(), createdAt: metadata.createdAt,
            updatedAt: metadata.updatedAt, state: metadata.state)
        return try Self(id: id, metadata: advanced, reminder: reminder, state: next, deliveredAt: deliveredAt)
    }
}
