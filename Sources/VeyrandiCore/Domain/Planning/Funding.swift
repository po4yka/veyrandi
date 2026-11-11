public enum FundingPurpose: String, Hashable, Sendable { case envelope, goal, plan, debtRepayment, protectedReserve }
public enum ContributionPolicy: Hashable, Sendable {
    case manual
    case fixed(Money)
    case topUp
    case amountByDate(FinancialDate)
    case recurring(ScopedReference<RecurrenceRule>)
    /// One contribution for each budget cycle count. The caller passes only the due slots.
    case recurringContribution(Money, everyCycles: Int)
}

public struct FundingDefinition: Hashable, Sendable {
    public let purpose: FundingPurpose
    public let target: Money?
    public let policy: ContributionPolicy
    /// Higher priority is funded first. Classification and budget `rank` fields order the other way: lower wins.
    public let priority: Int
    public let minimumReserve: Money?

    public init(
        purpose: FundingPurpose, target: Money? = nil, policy: ContributionPolicy = .manual,
        priority: Int = 0, minimumReserve: Money? = nil
    ) throws {
        if let target {
            try PlanningValidation.nonnegative(target)
            try target.requireEntryPrecision()
        }
        if let minimumReserve {
            try PlanningValidation.nonnegative(minimumReserve)
            try minimumReserve.requireEntryPrecision()
        }
        if case .fixed(let amount) = policy {
            try amount.requirePositive()
            try amount.requireEntryPrecision()
        }
        if case .recurringContribution(let amount, let every) = policy {
            try amount.requirePositive()
            try amount.requireEntryPrecision()
            guard every > 0 else { throw DomainValidationError.outOfRange("contribution cycles") }
            if let currency = target?.currency ?? minimumReserve?.currency, amount.currency != currency {
                throw DomainValidationError.currencyMismatch
            }
        }
        if let target, let minimumReserve, target.currency != minimumReserve.currency {
            throw DomainValidationError.currencyMismatch
        }
        if case .fixed(let amount) = policy, let currency = target?.currency ?? minimumReserve?.currency {
            guard amount.currency == currency else { throw DomainValidationError.currencyMismatch }
        }
        self.purpose = purpose
        self.target = target
        self.policy = policy
        self.priority = priority
        self.minimumReserve = minimumReserve
    }
}

public struct FundingTarget: DomainEntity, Hashable, Sendable {
    public static let stableTag = "FundingTarget"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let definition: FundingDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String, definition: FundingDefinition
    ) throws {
        try PlanningValidation.name(name)
        if case .recurring(let reference) = definition.policy { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.definition = definition
    }
}

public enum FundingSource: Hashable, Sendable {
    case pool
    case accountUnit(ScopedReference<AccountUnit>)
}

public struct FundingAssignment: Hashable, Sendable {
    public let money: Money
    public let source: FundingSource
    public let protected: Bool
    public let targetEstimate: Money?
    public let exchangeRate: ExchangeRateBasis?

    public init(
        money: Money, source: FundingSource = .pool, protected: Bool = false, targetEstimate: Money? = nil,
        exchangeRate: ExchangeRateBasis? = nil
    ) throws {
        try money.requirePositive()
        try money.requireEntryPrecision()
        if let targetEstimate {
            try PlanningValidation.nonnegative(targetEstimate)
            try PlanningValidation.conversion(source: money, target: targetEstimate, rate: exchangeRate)
        } else if exchangeRate != nil {
            throw DomainValidationError.invalidValue("funding estimate exchange basis")
        }
        self.money = money
        self.source = source
        self.protected = protected
        self.targetEstimate = targetEstimate
        self.exchangeRate = exchangeRate
    }
}

public struct FundingAllocation: DomainEntity, Hashable, Sendable {
    public static let stableTag = "FundingAllocation"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let target: ScopedReference<FundingTarget>
    public let assignment: FundingAssignment
    public let period: FinancialDateRange?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, target: ScopedReference<FundingTarget>,
        assignment: FundingAssignment, period: FinancialDateRange? = nil
    ) throws {
        try target.require(spaceID: metadata.spaceID)
        if case .accountUnit(let reference) = assignment.source { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.target = target
        self.assignment = assignment
        self.period = period
    }

    public func remaining(after uses: [FundingUse]) throws -> Money {
        try PlanningValidation.unique(uses.map(\.id))
        for use in uses {
            try use.metadata.require(spaceID: metadata.spaceID)
            guard use.allocation.id == id else { throw DomainValidationError.missingReference("funding allocation") }
            if use.metadata.state.hasFinancialEffect && assignment.protected {
                switch use.kind {
                case .released(let confirmed), .reassigned(_, let confirmed):
                    guard confirmed else {
                        throw DomainValidationError.invalidState("protected release requires confirmation")
                    }
                case .consumed: break
                }
            }
        }
        let consumed = try PlanningValidation.total(
            uses.filter { $0.metadata.state.hasFinancialEffect }.map(\.money), currency: assignment.money.currency)
        let remaining = consumed.isZero ? assignment.money : try assignment.money.subtracting(consumed)
        guard !remaining.amount.isNegative else { throw DomainValidationError.outOfRange("funding use") }
        return remaining
    }
}

public enum FundingUseKind: Hashable, Sendable {
    case consumed(ScopedReference<EventComponent>)
    case released(confirmedProtectedRelease: Bool)
    case reassigned(ScopedReference<FundingTarget>, confirmedProtectedRelease: Bool)
}

public struct FundingUse: DomainEntity, Hashable, Sendable {
    public static let stableTag = "FundingUse"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let allocation: ScopedReference<FundingAllocation>
    public let money: Money
    public let kind: FundingUseKind
    /// Why the person released or reversed the money, up to 200 characters.
    public let reason: String?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata,
        allocation: ScopedReference<FundingAllocation>, money: Money, kind: FundingUseKind, reason: String? = nil
    ) throws {
        try allocation.require(spaceID: metadata.spaceID)
        if let reason, DomainText.label(reason, maximumLength: 200) == nil {
            throw DomainValidationError.invalidValue("funding use reason")
        }
        try money.requirePositive()
        try money.requireEntryPrecision()
        switch kind {
        case .consumed(let reference): try reference.require(spaceID: metadata.spaceID)
        case .released: break
        case .reassigned(let reference, _): try reference.require(spaceID: metadata.spaceID)
        }
        self.id = id
        self.metadata = metadata
        self.allocation = allocation
        self.money = money
        self.kind = kind
        self.reason = reason
    }
}

public struct FundingAvailability: Hashable, Sendable {
    public let spaceID: SpaceID
    public let available: Money
    public let deficit: Money

    public init(spaceID: SpaceID, netEligibleCash: Money) throws {
        self.spaceID = spaceID
        available =
            netEligibleCash.amount.isNegative ? Money(.zero, currency: netEligibleCash.currency) : netEligibleCash
        deficit =
            netEligibleCash.amount.isNegative
            ? Money(try netEligibleCash.amount.negated(), currency: netEligibleCash.currency)
            : Money(.zero, currency: netEligibleCash.currency)
    }
}
