public enum FundingPurpose: String, Hashable, Sendable { case envelope, goal, plan, debtRepayment, protectedReserve }
public enum ContributionPolicy: Hashable, Sendable {
    case manual
    case fixed(Money)
    case topUp
    case amountByDate(FinancialDate)
    case recurring(ScopedReference<RecurrenceRule>)
    case recurringContribution(Money, everyCycles: Int)
}

public struct FundingDefinition: Hashable, Sendable {
    public let purpose: FundingPurpose
    public let target: Money?
    public let policy: ContributionPolicy
    public let priority: Int
    public let minimumReserve: Money?

    public init(
        purpose: FundingPurpose, target: Money? = nil, policy: ContributionPolicy = .manual,
        priority: Int = 0, minimumReserve: Money? = nil
    ) throws {
        if let target {
            try DomainValidation.nonnegative(target)
            try target.requireEntryPrecision()
        }
        if let minimumReserve {
            try DomainValidation.nonnegative(minimumReserve)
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
        try DomainValidation.name(name)
        if case .recurring(let reference) = definition.policy { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.definition = definition
    }
}
