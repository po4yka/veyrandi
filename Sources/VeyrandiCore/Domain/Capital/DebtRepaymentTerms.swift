public struct DebtRepaymentTerms: Hashable, Sendable {
    public static let defaultPriority = 1000
    public static let none = Self()
    public let minimum: Money?
    public let priority: Int
    public let pause: FinancialDateRange?

    private init() {
        minimum = nil; priority = Self.defaultPriority; pause = nil
    }

    public init(minimum: Money? = nil, priority: Int = defaultPriority, pause: FinancialDateRange? = nil) throws {
        guard (0...1_000_000).contains(priority) else { throw DomainValidationError.outOfRange("debt priority") }
        if let minimum {
            try PlanningValidation.nonnegative(minimum)
            try minimum.requireEntryPrecision()
        }
        self.minimum = minimum; self.priority = priority; self.pause = pause
    }
}

public enum RetainedDebtPayoffStrategy: String, Hashable, Sendable, CaseIterable {
    case avalanche, snowball, priority
}

public struct RetainedDebtPayoffRow: Hashable, Sendable {
    public let date: FinancialDate
    public let debt: ScopedReference<Debt>
    public let principal: Money
    public let interest: Money
    public let fees: Money
    public let total: Money

    public init(
        date: FinancialDate, debt: ScopedReference<Debt>, principal: Money, interest: Money, fees: Money, total: Money
    ) throws {
        for money in [principal, interest, fees] { try money.require(currency: total.currency) }
        self.date = date; self.debt = debt; self.principal = principal; self.interest = interest; self.fees = fees
        self.total = total
    }
}

public struct RetainedDebtPayoff: Hashable, Sendable {
    public let strategy: RetainedDebtPayoffStrategy
    public let budget: Money
    public let start: FinancialDate
    public let horizonMonths: Int
    public let rows: [RetainedDebtPayoffRow]
    public let remaining: Money
    public let interest: Money
    public let completed: Bool
    public let sourceDigest: String

    public var spanMonths: Int {
        guard let first = rows.first?.date, let last = rows.last?.date else { return 0 }
        return (last.year - first.year) * 12 + last.month - first.month + 1
    }

    public init(
        strategy: RetainedDebtPayoffStrategy, budget: Money, start: FinancialDate, horizonMonths: Int,
        rows: [RetainedDebtPayoffRow], remaining: Money, interest: Money, completed: Bool, sourceDigest: String
    ) throws {
        guard (1...600).contains(horizonMonths), rows.count <= 76800, !sourceDigest.isEmpty else {
            throw DomainValidationError.outOfRange("retained debt payoff")
        }
        try budget.requirePositive()
        try remaining.require(currency: budget.currency)
        try interest.require(currency: budget.currency)
        for row in rows { try row.principal.require(currency: budget.currency) }
        self.strategy = strategy; self.budget = budget; self.start = start; self.horizonMonths = horizonMonths
        self.rows = rows; self.remaining = remaining; self.interest = interest; self.completed = completed
        self.sourceDigest = sourceDigest
    }
}

extension DebtTerms {
    public static var openEnd: FinancialDate { get throws { try FinancialDate(year: 9999, month: 12, day: 31) } }
}
