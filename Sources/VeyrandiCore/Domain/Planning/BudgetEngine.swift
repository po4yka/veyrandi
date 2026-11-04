import Foundation

public struct BudgetCalculationSelection: Hashable, Sendable {
    public var rules: [BudgetRule] = []
    public var dateBasis: LedgerDateBasis = .financial
    public var includeCategoryDescendants = true
    public var tagLinks: [TagLink] = []
    public var contextLinks: [ContextLink] = []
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
    /// True when the stated capacity is positive, no effective capacity is left, and spending is positive.
    public let capacityExhausted: Bool
    public let closedSpending: ExactQuantity?
    public let closedDivergence: ExactQuantity?
    /// Gaps of this period, each ending with the period id.
    public let gaps: [String]
    /// True when no gap affects this period, so spending, capacity and divergence are exact.
    public var isComplete: Bool { gaps.isEmpty }
    /// What the gaps of this period name, for a caller that must tell one cause from another.
    public var gapCauses: BudgetPeriodGapCauses {
        var causes = BudgetPeriodGapCauses()
        for gap in gaps {
            if gap.hasPrefix(Self.capacityGap) {
                causes.capacityUnknown = true
                continue
            }
            let code = gap.hasPrefix(Self.missingRateGap) ? gap.dropFirst(Self.missingRateGap.count) : ""
            if let currency = try? Currency(code: String(code.prefix { $0 != " " })) {
                causes.missingRates.insert(currency)
            } else {
                causes.hasOther = true
            }
        }
        return causes
    }
    static let missingRateGap = "budget FX "
    static let capacityGap = "budget capacity "
    public func reaches(_ threshold: ExactRational) throws -> Bool? {
        guard !threshold.isNegative else { throw DomainValidationError.outOfRange("budget threshold") }
        guard let ratio else { return capacityExhausted ? true : nil }
        return try ratio.compared(to: threshold) != .orderedAscending
    }
}
/// The causes in the gaps of one budget period.
public struct BudgetPeriodGapCauses: Hashable, Sendable {
    /// The currencies of the records of this period that lack a rate.
    public var missingRates: Set<Currency> = []
    /// The period has no known capacity: it has no limit, or the carry into it is unknown.
    public var capacityUnknown = false
    /// A gap of another kind.
    public var hasOther = false
}
public enum BudgetEngine {
    public static func evaluate(
        _ input: BudgetCalculationInput, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        try context.requireCurrent(current)
        try validate(input, context: context)
        let context = try capturing(input, in: context)
        guard input.budget.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "budget-period-v1", value: nil, gaps: ["inactive budget"])
        }
        var state = try BudgetCalculationState(input: input, context: context)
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

extension BudgetEngine {
    /// The context with every input revision of `input` captured, so a result names exactly what it read.
    static func capturing(
        _ input: BudgetCalculationInput, in context: FinancialCalculationContext
    ) throws -> FinancialCalculationContext {
        let captured =
            try [budgetCapture(input)]
            + input.periods.map { try periodCapture($0, input: input) }
            + input.selection.rules.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
            + input.selection.contextLinks.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) }
            + FinancialLedgerCapture.records(input.ledger) + captureFunding(input)
        return try context.capturing(captured)
    }
    /// The gaps of the spending of one period, each ending with the period id and listed once.
    static func tagged(_ gaps: [String], period: BudgetPeriod) -> [String] {
        gaps.reduce(into: [String]()) { list, gap in
            let text = gap + " period \(period.id.rawValue)"
            if !list.contains(text) { list.append(text) }
        }
    }
    /// Captures the inputs that change a result but are not records: selection flags and associations.
    static func budgetCapture(_ input: BudgetCalculationInput) throws -> CalculationInputRevision {
        let selection = input.selection
        return try FinancialInputCapture.record(
            ScopedReference(spaceID: input.budget.metadata.spaceID, id: input.budget.id),
            metadata: input.budget.metadata,
            values: [
                .label(name: "dateBasis", value: selection.dateBasis.rawValue),
                .label(name: "includeCategoryDescendants", value: String(selection.includeCategoryDescendants)),
                .label(name: "tagLinks", value: canonical(selection.tagLinks)),
            ])
    }
    static func periodCapture(
        _ period: BudgetPeriod, input: BudgetCalculationInput
    ) throws -> CalculationInputRevision {
        var values: [CalculationInputValue] = []
        if let closed = input.retained.closedBases[period.id] {
            values.append(.exact(name: "closedBasis", value: closed))
        }
        if let source = input.retained.cashFunding[period.id] {
            values.append(.label(name: "cashFundingTarget", value: source.target.id.rawValue.uuidString))
        }
        return try FinancialInputCapture.record(
            ScopedReference(spaceID: period.metadata.spaceID, id: period.id), metadata: period.metadata,
            values: values)
    }
    private static func canonical(_ links: [TagLink]) -> String {
        links.map { link in
            let target: String
            switch link.target {
            case .event(let reference): target = "event:" + reference.id.rawValue.uuidString
            case .component(let reference): target = "component:" + reference.id.rawValue.uuidString
            case .split(let reference): target = "split:" + reference.id.rawValue.uuidString
            }
            return target + "=" + link.tag.id.rawValue.uuidString
        }
        .sorted().joined(separator: ";")
    }
}
