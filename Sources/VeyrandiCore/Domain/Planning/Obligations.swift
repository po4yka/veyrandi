public enum ObligationDirection: String, Hashable, Sendable {
    case payable, receivable
}

public enum ObligationOwner: Hashable, Sendable {
    case independent
    case subscription(ScopedReference<Subscription>)
    case plan(ScopedReference<PlannedSpending>)
    case debt(ScopedReference<Debt>)
    case installment(ScopedReference<InstallmentAgreement>)

    func require(spaceID: SpaceID) throws {
        switch self {
        case .independent: break
        case .subscription(let reference): try reference.require(spaceID: spaceID)
        case .plan(let reference): try reference.require(spaceID: spaceID)
        case .debt(let reference): try reference.require(spaceID: spaceID)
        case .installment(let reference): try reference.require(spaceID: spaceID)
        }
    }
}

public struct ObligationTerms: Hashable, Sendable {
    public let direction: ObligationDirection
    public let due: Money
    public let dueDate: FinancialDate
    public let owner: ObligationOwner

    public init(
        direction: ObligationDirection, due: Money, dueDate: FinancialDate, owner: ObligationOwner = .independent
    ) throws {
        try due.requirePositive()
        try due.requireEntryPrecision()
        self.direction = direction
        self.due = due
        self.dueDate = dueDate
        self.owner = owner
    }
}

public struct Obligation: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Obligation"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let terms: ObligationTerms

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, terms: ObligationTerms) throws {
        try terms.owner.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.terms = terms
    }

    public func remaining(
        after coverage: [PaidCoverage], waived: Money? = nil, cancelled: Money? = nil
    ) throws -> Money {
        try PlanningValidation.unique(coverage.map(\.id))
        for item in coverage {
            try item.metadata.require(spaceID: metadata.spaceID)
            guard item.obligation.id == id else { throw DomainValidationError.missingReference("obligation") }
        }
        let settled = try PlanningValidation.total(
            coverage.filter { $0.metadata.state.hasFinancialEffect }.map(\.amounts.obligationMoney),
            currency: terms.due.currency)
        let waivedValue = waived ?? Money(.zero, currency: terms.due.currency)
        let cancelledValue = cancelled ?? Money(.zero, currency: terms.due.currency)
        try PlanningValidation.nonnegative(waivedValue)
        try PlanningValidation.nonnegative(cancelledValue)
        let remaining = try terms.due.subtracting(settled).subtracting(waivedValue).subtracting(cancelledValue)
        guard !remaining.amount.isNegative else { throw DomainValidationError.outOfRange("obligation coverage") }
        return remaining
    }
}

public struct CoverageAmounts: Hashable, Sendable {
    public let obligationMoney: Money
    public let actualMoney: Money
    public let exchangeRate: ExchangeRateBasis?

    public init(obligationMoney: Money, actualMoney: Money, exchangeRate: ExchangeRateBasis? = nil) throws {
        try obligationMoney.requirePositive()
        try actualMoney.requirePositive()
        try obligationMoney.requireEntryPrecision()
        try actualMoney.requireEntryPrecision()
        try PlanningValidation.conversion(source: actualMoney, target: obligationMoney, rate: exchangeRate)
        self.obligationMoney = obligationMoney
        self.actualMoney = actualMoney
        self.exchangeRate = exchangeRate
    }
}

public struct PaidCoverage: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PaidCoverage"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let obligation: ScopedReference<Obligation>
    public let actualComponent: ScopedReference<EventComponent>
    public let amounts: CoverageAmounts

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata,
        obligation: ScopedReference<Obligation>, actualComponent: ScopedReference<EventComponent>,
        amounts: CoverageAmounts
    ) throws {
        try obligation.require(spaceID: metadata.spaceID)
        try actualComponent.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.obligation = obligation
        self.actualComponent = actualComponent
        self.amounts = amounts
    }
}

public enum CoverageValidation {
    /// The effective coverage that does not count on a read: coverage of a removed record, and every coverage of
    /// a record whose amount is below their total. Acceptance uses `validateActualCoverage`, which refuses both.
    static func inactiveCoverage(
        _ coverage: [PaidCoverage], actuals: CalendarActuals
    ) throws -> Set<EntityID<PaidCoverage>> {
        var inactive: Set<EntityID<PaidCoverage>> = []
        let byComponent = Dictionary(
            grouping: coverage.filter { $0.metadata.state.hasFinancialEffect }, by: \.actualComponent)
        for reference in byComponent.keys.sorted(by: PlanningValidation.identifierOrder) {
            let items = byComponent[reference, default: []]
            if actuals.removed.contains(reference) {
                inactive.formUnion(items.map(\.id))
            } else if let limit = actuals.available[reference] {
                let sum = try PlanningValidation.total(items.map(\.amounts.actualMoney), currency: limit.currency)
                if sum.amount > limit.amount { inactive.formUnion(items.map(\.id)) }
            }
        }
        return inactive
    }

    /// Coverage without financial effect is ignored. Components are checked in identifier order for a stable error.
    public static func validateActualCoverage(
        _ coverage: [PaidCoverage], available: [ScopedReference<EventComponent>: Money]
    ) throws {
        try PlanningValidation.unique(coverage.map(\.id))
        let byComponent = Dictionary(
            grouping: coverage.filter { $0.metadata.state.hasFinancialEffect }, by: \.actualComponent)
        for reference in byComponent.keys.sorted(by: PlanningValidation.identifierOrder) {
            guard let limit = available[reference] else {
                throw DomainValidationError.missingReference("actual coverage basis")
            }
            let sum = try PlanningValidation.total(
                byComponent[reference, default: []].map(\.amounts.actualMoney), currency: limit.currency)
            guard sum.amount <= limit.amount else { throw DomainValidationError.outOfRange("actual coverage") }
        }
    }
}
