import Foundation

public enum ReminderSchedule: Hashable, Sendable {
    case day(FinancialDate, timeZoneID: String)
    case recurrence(ScopedReference<RecurrenceRule>)

    public func require(spaceID: SpaceID) throws {
        switch self {
        case .day(_, let timeZoneID):
            guard TimeZone(identifier: timeZoneID) != nil else {
                throw DomainValidationError.invalidValue("reminder time zone")
            }
        case .recurrence(let reference): try reference.require(spaceID: spaceID)
        }
    }
}

public struct ReminderDefinition: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let target: EntityPointer
    public let schedule: ReminderSchedule
    public let enabled: Bool

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, target: EntityPointer,
        schedule: ReminderSchedule, enabled: Bool = true
    ) throws {
        try target.require(spaceID: metadata.spaceID)
        try schedule.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.target = target
        self.schedule = schedule
        self.enabled = enabled
    }
}

public enum ReminderDeliveryState: Hashable, Sendable {
    case scheduled, generated, notified, missed, blocked, unknown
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
}
