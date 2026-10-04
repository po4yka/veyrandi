public struct BudgetCalculationSelection: Hashable, Sendable {
    public var rules: [BudgetRule] = []
    public var dateBasis: LedgerDateBasis = .financial
    public var includeCategoryDescendants = true
    public var tags: [EntityID<ClassificationSplit>: Set<ScopedReference<Tag>>] = [:]
    public var contexts: [EntityID<ClassificationSplit>: Set<ScopedReference<Context>>] = [:]
    public init() {}
}
public struct BudgetRetainedBasis: Hashable, Sendable {
    public var closedBases: [EntityID<BudgetPeriod>: ExactQuantity] = [:]
    public var cashFunding: [EntityID<BudgetPeriod>: BudgetCashFunding] = [:]
    public init() {}
}
public struct BudgetCalculationInput: Hashable, Sendable {
    public let budget: Budget
    public let periods: [BudgetPeriod]
    public let ledger: LedgerBook
    public let selection: BudgetCalculationSelection
    public let retained: BudgetRetainedBasis
    public init(
        budget: Budget, periods: [BudgetPeriod], ledger: LedgerBook,
        selection: BudgetCalculationSelection = .init(), retained: BudgetRetainedBasis = .init()
    ) {
        self.budget = budget
        self.periods = periods
        self.ledger = ledger
        self.selection = selection
        self.retained = retained
    }
}
public struct BudgetPeriodCalculation: Hashable, Sendable {
    public let period: EntityID<BudgetPeriod>
    public let spending: ExactQuantity
    public let capacity: ExactQuantity?
    public let remaining: ExactQuantity?
    public let carry: ExactQuantity?
    public let ratio: ExactRational?
    public let closedSpending: ExactQuantity?
    public let closedDivergence: ExactQuantity?
    public func reaches(_ threshold: ExactRational) throws -> Bool? {
        guard !threshold.isNegative else { throw DomainValidationError.outOfRange("budget threshold") }
        guard let ratio else { return nil }
        return try ratio.compared(to: threshold) != .orderedAscending
    }
}
public enum BudgetEngine {
    public static func evaluate(
        _ input: BudgetCalculationInput, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        try context.requireCurrent(current)
        try validate(input, context: context)
        let captured =
            [PlanningEngineCapture.record(input.budget.id, input.budget.metadata)]
            + input.periods.map { PlanningEngineCapture.record($0.id, $0.metadata) }
            + input.selection.rules.map { PlanningEngineCapture.record($0.id, $0.metadata) }
            + PlanningEngineCapture.ledger(input.ledger) + captureFunding(input)
        let context = try context.capturing(captured)
        guard input.budget.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "budget-period-v1", value: nil, gaps: ["inactive budget"])
        }
        var state = BudgetCalculationState(input: input, context: context)
        let periods = input.periods.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.definition.dates.start < $1.definition.dates.start }
        for period in periods { try state.include(period) }
        return try FinancialCalculationResult(
            context: context, formula: "budget-period-v1", value: state.results, gaps: state.gaps)

    }
}

extension BudgetEngine {
    static func rollover(_ remaining: ExactQuantity, policy: BudgetRollover) throws -> ExactQuantity {
        var carry: ExactQuantity
        switch policy.mode {
        case .none: carry = ExactQuantity(value: .zero, unit: remaining.unit)
        case .positiveOnly: carry = PlanningEngineArithmetic.positive(remaining)
        case .signed: carry = remaining
        }
        if carry.value.isPositive, let cap = policy.cap {
            carry = try PlanningEngineArithmetic.minimum(carry, MoneyCalculations.quantity(cap))
        }
        return carry
    }
}
