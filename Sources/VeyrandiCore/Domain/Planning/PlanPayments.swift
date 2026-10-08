public enum MilestoneStatus: String, Hashable, Sendable { case pending, fulfilled, waived, cancelled }

public struct PaymentStage: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PaymentStage"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let component: ScopedReference<CostComponent>
    public let obligation: ScopedReference<Obligation>
    public let dueDate: FinancialDate

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, component: ScopedReference<CostComponent>,
        obligation: ScopedReference<Obligation>, dueDate: FinancialDate
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        try obligation.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.component = component
        self.obligation = obligation
        self.dueDate = dueDate
    }
}

public struct Milestone: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Milestone"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let plan: ScopedReference<PlannedSpending>
    public let name: String
    public let status: MilestoneStatus

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, plan: ScopedReference<PlannedSpending>,
        name: String, status: MilestoneStatus = .pending
    ) throws {
        try plan.require(spaceID: metadata.spaceID)
        try PlanningValidation.name(name)
        self.id = id
        self.metadata = metadata
        self.plan = plan
        self.name = name
        self.status = status
    }
}

public struct PlanActualLink: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PlanActualLink"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let cost: ScopedReference<CostComponent>
    public let actual: ScopedReference<EventComponent>
    public let share: Money

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, cost: ScopedReference<CostComponent>,
        actual: ScopedReference<EventComponent>, share: Money
    ) throws {
        try cost.require(spaceID: metadata.spaceID)
        try actual.require(spaceID: metadata.spaceID)
        try share.requirePositive()
        self.id = id
        self.metadata = metadata
        self.cost = cost
        self.actual = actual
        self.share = share
    }

    public static func validate(_ links: [Self], actual: ScopedReference<EventComponent>, available: Money) throws {
        try PlanningValidation.unique(links.map(\.id))
        for link in links {
            guard link.actual == actual else { throw DomainValidationError.missingReference("plan actual") }
        }
        let sum = try PlanningValidation.total(
            links.filter { $0.metadata.state.hasFinancialEffect }.map(\.share), currency: available.currency)
        guard sum.amount <= available.amount else { throw DomainValidationError.outOfRange("plan actual allocation") }
    }
}

public struct DepositExposureAmounts: Hashable, Sendable {
    public let paid: Money
    public let returned: Money
    public let retained: Money
    public let disputed: Money

    public init(paid: Money, returned: Money, retained: Money, disputed: Money) throws {
        for money in [paid, returned, retained, disputed] { try PlanningValidation.nonnegative(money) }
        guard disputed.currency == paid.currency else { throw DomainValidationError.currencyMismatch }
        let settled = try returned.adding(retained)
        let outstanding = try paid.subtracting(settled)
        guard !outstanding.amount.isNegative, disputed.amount <= outstanding.amount else {
            throw DomainValidationError.outOfRange("deposit exposure")
        }
        self.paid = paid
        self.returned = returned
        self.retained = retained
        self.disputed = disputed
    }

    public var outstanding: Money { get throws { try paid.subtracting(returned).subtracting(retained) } }
}

public struct DepositExposure: DomainEntity, Hashable, Sendable {
    public static let stableTag = "DepositExposure"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let cost: ScopedReference<CostComponent>
    public let payment: ScopedReference<EventComponent>
    public let amounts: DepositExposureAmounts

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, cost: ScopedReference<CostComponent>,
        payment: ScopedReference<EventComponent>, amounts: DepositExposureAmounts
    ) throws {
        try cost.require(spaceID: metadata.spaceID)
        try payment.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.cost = cost
        self.payment = payment
        self.amounts = amounts
    }
}

public enum ScenarioAssumption: Hashable, Sendable {
    case amount(name: String, value: Money)
    case rate(name: String, value: ExactDecimal)
    case date(name: String, value: FinancialDate)
    case period(name: String, value: FinancialDateRange)
}

public struct Scenario: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Scenario"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let assumptions: [ScenarioAssumption]
    public let snapshot: ScopedReference<CalculationSnapshot>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        assumptions: [ScenarioAssumption], snapshot: ScopedReference<CalculationSnapshot>? = nil
    ) throws {
        try PlanningValidation.name(name)
        try snapshot?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.name = name
        self.assumptions = assumptions
        self.snapshot = snapshot
    }
}
