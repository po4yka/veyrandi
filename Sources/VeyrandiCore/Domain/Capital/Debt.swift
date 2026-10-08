public enum DebtDirection: String, Hashable, Sendable { case owed, receivable }

public struct DebtDefinition: Hashable, Sendable {
    public let name: String
    public let direction: DebtDirection
    public let principal: Money
    public let liabilityAccount: ScopedReference<AccountUnit>?
    public let repaymentTarget: ScopedReference<FundingTarget>?

    public init(
        name: String, direction: DebtDirection, principal: Money,
        liabilityAccount: ScopedReference<AccountUnit>? = nil, repaymentTarget: ScopedReference<FundingTarget>? = nil
    ) throws {
        try PlanningValidation.name(name)
        try PlanningValidation.nonnegative(principal)
        try principal.requireEntryPrecision()
        self.name = name
        self.direction = direction
        self.principal = principal
        self.liabilityAccount = liabilityAccount
        self.repaymentTarget = repaymentTarget
    }
}

public struct Debt: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Debt"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: DebtDefinition

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: DebtDefinition) throws {
        try definition.liabilityAccount?.require(spaceID: metadata.spaceID)
        try definition.repaymentTarget?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.definition = definition
    }
}

public struct DebtTerms: DomainEntity, Hashable, Sendable {
    public static let stableTag = "DebtTerms"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let debt: ScopedReference<Debt>
    public let effective: FinancialDateRange
    public let annualRate: ExactDecimal

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, debt: ScopedReference<Debt>,
        effective: FinancialDateRange, annualRate: ExactDecimal
    ) throws {
        try debt.require(spaceID: metadata.spaceID)
        guard !annualRate.isNegative else { throw DomainValidationError.outOfRange("debt rate") }
        self.id = id
        self.metadata = metadata
        self.debt = debt
        self.effective = effective
        self.annualRate = annualRate
    }
}
