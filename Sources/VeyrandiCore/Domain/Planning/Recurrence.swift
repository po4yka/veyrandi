public enum RecurrenceSchedule: Hashable, Sendable {
    case daily(every: Int)
    case weekly(every: Int, weekdays: Set<Int>)
    case monthly(every: Int, day: Int)
    case yearly(every: Int, month: Int, day: Int)
    case interval(days: Int)

    /// The largest `every` per unit is the span of the representable years 1 to 9999. A larger value can never
    /// produce a second slot, and it keeps the seek arithmetic of the calendar far from integer overflow.
    public func validate() throws {
        switch self {
        case .daily(let every), .interval(let every):
            guard (1...3_652_059).contains(every) else { throw DomainValidationError.outOfRange("schedule interval") }
        case .weekly(let every, let weekdays):
            guard (1...521_723).contains(every), !weekdays.isEmpty, weekdays.allSatisfy({ (1...7).contains($0) }) else {
                throw DomainValidationError.outOfRange("weekdays")
            }
        case .monthly(let every, let day):
            guard (1...119_988).contains(every), (1...31).contains(day) else {
                throw DomainValidationError.outOfRange("monthly day")
            }
        case .yearly(let every, let month, let day):
            guard (1...9_999).contains(every) else { throw DomainValidationError.outOfRange("annual interval") }
            _ = try FinancialDate(year: 2000, month: month, day: day)
        }
    }
}

public enum MissingDayPolicy: String, Hashable, Sendable { case lastValidDay, skip }

public struct ScheduleClock: Hashable, Sendable {
    public let hour: Int?
    public let minute: Int?
    public let timeZoneIdentifier: String

    public init(timeZoneIdentifier: String, hour: Int? = nil, minute: Int? = nil) throws {
        guard DomainTimeZone.zone(for: timeZoneIdentifier) != nil else {
            throw DomainValidationError.invalidValue("timezone")
        }
        guard (hour == nil) == (minute == nil), hour.map({ (0...23).contains($0) }) ?? true,
            minute.map({ (0...59).contains($0) }) ?? true
        else {
            throw DomainValidationError.outOfRange("local schedule time")
        }
        self.hour = hour
        self.minute = minute
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

public struct RecurrenceSettings: Hashable, Sendable {
    public let schedule: RecurrenceSchedule
    public let clock: ScheduleClock
    public let missingDay: MissingDayPolicy

    public init(
        schedule: RecurrenceSchedule, clock: ScheduleClock,
        missingDay: MissingDayPolicy = .lastValidDay
    ) throws {
        try schedule.validate()
        self.schedule = schedule
        self.clock = clock
        self.missingDay = missingDay
    }
}

public struct RecurrenceTerms: DomainEntity, Hashable, Sendable {
    public static let stableTag = "RecurrenceTerms"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let effective: FinancialDateRange
    public let settings: RecurrenceSettings
    public let pauses: [FinancialDateRange]

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, effective: FinancialDateRange,
        settings: RecurrenceSettings, pauses: [FinancialDateRange] = []
    ) throws {
        for pause in pauses {
            guard pause.start >= effective.start, pause.end <= effective.end else {
                throw DomainValidationError.outOfRange("pause outside terms")
            }
        }
        self.id = id
        self.metadata = metadata
        self.effective = effective
        self.settings = settings
        self.pauses = pauses
    }
}

public struct RecurrenceRule: DomainEntity, Hashable, Sendable {
    public static let stableTag = "RecurrenceRule"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let terms: [ScopedReference<RecurrenceTerms>]

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        terms: [ScopedReference<RecurrenceTerms>]
    ) throws {
        try PlanningValidation.name(name)
        try PlanningValidation.unique(terms)
        for reference in terms { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.terms = terms
    }
}

public struct OccurrenceKey: Hashable, Sendable {
    public let rule: ScopedReference<RecurrenceRule>
    /// The terms record that generated the slot. It is provenance; the economic identity is the rule and slot.
    public let terms: ScopedReference<RecurrenceTerms>
    public let slot: FinancialDate

    public init(rule: ScopedReference<RecurrenceRule>, terms: ScopedReference<RecurrenceTerms>, slot: FinancialDate) {
        self.rule = rule
        self.terms = terms
        self.slot = slot
    }
}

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
        case .failed(let reason): try PlanningValidation.name(reason)
        }
        self.id = id
        self.metadata = metadata
        self.key = key
        self.outcome = outcome
    }

    public static func validateUniqueKeys(_ occurrences: [Self]) throws {
        try PlanningValidation.unique(occurrences.map(\.id))
        try PlanningValidation.unique(occurrences.map(\.key))
    }

    /// The economic identity of an effective occurrence is its rule and slot. The terms reference is provenance only.
    public static func validateUniqueSlots(_ occurrences: [Self]) throws {
        struct Slot: Hashable {
            let rule: ScopedReference<RecurrenceRule>
            let slot: FinancialDate
        }
        let effective = occurrences.filter { $0.metadata.state.hasFinancialEffect }
        try PlanningValidation.unique(effective.map { Slot(rule: $0.key.rule, slot: $0.key.slot) })
    }

}
