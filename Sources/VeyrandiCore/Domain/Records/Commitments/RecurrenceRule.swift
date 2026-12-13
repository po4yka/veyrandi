public enum RecurrenceSchedule: Hashable, Sendable {
    case daily(every: Int)
    case weekly(every: Int, weekdays: Set<Int>)
    case monthly(every: Int, day: Int)
    case yearly(every: Int, month: Int, day: Int)
    case interval(days: Int)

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
        try DomainValidation.name(name)
        try DomainValidation.unique(terms)
        for reference in terms { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.terms = terms
    }
}

public struct OccurrenceKey: Hashable, Sendable {
    public let rule: ScopedReference<RecurrenceRule>
    public let terms: ScopedReference<RecurrenceTerms>
    public let slot: FinancialDate

    public init(rule: ScopedReference<RecurrenceRule>, terms: ScopedReference<RecurrenceTerms>, slot: FinancialDate) {
        self.rule = rule
        self.terms = terms
        self.slot = slot
    }
}
