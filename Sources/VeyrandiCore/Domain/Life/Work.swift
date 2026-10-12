public import Foundation

public enum PayBasis: Hashable, Sendable { case hourly(Money), fixed(Money), piece(Money, unitName: String) }

public struct PayAdjustments: Hashable, Sendable {
    public let overtimeMultiplier: ExactDecimal
    public let userDeductionRate: ExactDecimal

    public init(overtimeMultiplier: ExactDecimal = .one, userDeductionRate: ExactDecimal = .zero) throws {
        guard overtimeMultiplier >= .one else { throw DomainValidationError.outOfRange("overtime multiplier") }
        try PlanningValidation.fraction(userDeductionRate)
        self.overtimeMultiplier = overtimeMultiplier
        self.userDeductionRate = userDeductionRate
    }
}

public struct Job: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Job"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let incomeComponents: [ScopedReference<EventComponent>]

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        incomeComponents: [ScopedReference<EventComponent>] = []
    ) throws {
        try PlanningValidation.name(name)
        try PlanningValidation.unique(incomeComponents)
        for reference in incomeComponents { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.incomeComponents = incomeComponents
    }
}

public struct PayTerms: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PayTerms"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let job: ScopedReference<Job>
    public let effective: FinancialDateRange
    public let definition: PayDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, job: ScopedReference<Job>,
        effective: FinancialDateRange, definition: PayDefinition
    ) throws {
        try job.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.job = job
        self.effective = effective
        self.definition = definition
    }
}

public struct PayDefinition: Hashable, Sendable {
    public let basis: PayBasis
    public let adjustments: PayAdjustments

    public init(basis: PayBasis, adjustments: PayAdjustments) throws {
        switch basis {
        case .hourly(let money), .fixed(let money): try money.requirePositive()
        case .piece(let money, let unitName):
            try money.requirePositive()
            try PlanningValidation.name(unitName)
        }
        self.basis = basis
        self.adjustments = adjustments
    }
}

public struct ShiftTiming: Hashable, Sendable {
    public let startedAt: Date
    public let endedAt: Date
    public let unpaidBreakSeconds: TimeInterval
    /// Paid time in whole milliseconds, rounded half-even, so exact pay never depends on binary noise.
    public let paidMilliseconds: Int64

    public init(startedAt: Date, endedAt: Date, unpaidBreakSeconds: TimeInterval = 0) throws {
        guard startedAt.timeIntervalSinceReferenceDate.isFinite, endedAt.timeIntervalSinceReferenceDate.isFinite,
            endedAt >= startedAt, unpaidBreakSeconds.isFinite, unpaidBreakSeconds >= 0,
            unpaidBreakSeconds <= endedAt.timeIntervalSince(startedAt)
        else {
            throw DomainValidationError.outOfRange("shift timing")
        }
        let milliseconds = ((endedAt.timeIntervalSince(startedAt) - unpaidBreakSeconds) * 1000)
            .rounded(.toNearestOrEven)
        guard let paid = Int64(exactly: milliseconds) else { throw DomainValidationError.outOfRange("shift timing") }
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.unpaidBreakSeconds = unpaidBreakSeconds
        self.paidMilliseconds = paid
    }

    public var paidSeconds: TimeInterval { endedAt.timeIntervalSince(startedAt) - unpaidBreakSeconds }
}

public struct Shift: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Shift"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let job: ScopedReference<Job>
    public let terms: ScopedReference<PayTerms>
    public let timing: ShiftTiming

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, job: ScopedReference<Job>,
        terms: ScopedReference<PayTerms>, timing: ShiftTiming
    ) throws {
        try job.require(spaceID: metadata.spaceID)
        try terms.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.job = job
        self.terms = terms
        self.timing = timing
    }
}

public struct WorkEstimate: DomainEntity, Hashable, Sendable {
    public static let stableTag = "WorkEstimate"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let job: ScopedReference<Job>
    public let period: FinancialDateRange
    public let estimatedPay: Money?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, job: ScopedReference<Job>,
        period: FinancialDateRange, estimatedPay: Money? = nil
    ) throws {
        try job.require(spaceID: metadata.spaceID)
        if let estimatedPay { try PlanningValidation.nonnegative(estimatedPay) }
        self.id = id
        self.metadata = metadata
        self.job = job
        self.period = period
        self.estimatedPay = estimatedPay
    }
}
