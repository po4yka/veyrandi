public enum DebtPayoffStrategy: Hashable, Sendable {
    case avalanche, snowball, priority([ScopedReference<Debt>])
}
public enum DebtPaymentOrder: Hashable, Sendable { case feesInterestPrincipal, interestFeesPrincipal }

public struct DebtPayoffLoan: Hashable, Sendable {
    public let input: DebtCalculationInput
    public let minimum: Money
    public let feesByDate: [FinancialDate: Money]
    public let pauses: [FinancialDateRange]
    public init(
        input: DebtCalculationInput, minimum: Money,
        feesByDate: [FinancialDate: Money] = [:], pauses: [FinancialDateRange] = []
    ) throws {
        try minimum.require(currency: input.debt.definition.principal.currency)
        try PlanningValidation.nonnegative(minimum)
        try minimum.requireEntryPrecision()
        for fee in feesByDate.values {
            try fee.require(currency: minimum.currency)
            try PlanningValidation.nonnegative(fee)
            try fee.requireEntryPrecision()
        }
        self.input = input
        self.minimum = minimum
        self.feesByDate = feesByDate
        self.pauses = pauses
    }
}

public struct DebtPayoffRequest: Hashable, Sendable {
    public let loans: [DebtPayoffLoan]
    public let dates: [FinancialDate]
    public let budgets: [FinancialDate: Money]
    public let strategy: DebtPayoffStrategy
    public let order: DebtPaymentOrder
    public init(
        loans: [DebtPayoffLoan], dates: [FinancialDate], budgets: [FinancialDate: Money],
        strategy: DebtPayoffStrategy = .avalanche, order: DebtPaymentOrder = .feesInterestPrincipal
    ) {
        self.loans = loans
        self.dates = dates
        self.budgets = budgets
        self.strategy = strategy
        self.order = order
    }
}

public struct DebtPayoffPayment: Hashable, Sendable {
    public let actualSettlement: ScopedReference<DebtSettlement>?
    public let debt: ScopedReference<Debt>
    public let date: FinancialDate
    public let principal: Money
    public let exactPrincipal: ExactQuantity
    public let exactInterest: ExactQuantity
    public let exactFees: ExactQuantity
    public let interest: Money
    public let fees: Money
    init(
        actualSettlement: ScopedReference<DebtSettlement>?, debt: ScopedReference<Debt>, date: FinancialDate,
        principal: Money, exactPrincipal: ExactQuantity, exactInterest: ExactQuantity, exactFees: ExactQuantity,
        interest: Money, fees: Money
    ) {
        self.actualSettlement = actualSettlement; self.debt = debt; self.date = date; self.principal = principal
        self.exactPrincipal = exactPrincipal; self.exactInterest = exactInterest; self.exactFees = exactFees
        self.interest = interest; self.fees = fees
    }
    public func merging(_ other: Self) throws -> Self {
        try .init(
            actualSettlement: nil, debt: debt, date: date, principal: principal.adding(other.principal),
            exactPrincipal: exactPrincipal.adding(other.exactPrincipal),
            exactInterest: exactInterest.adding(other.exactInterest), exactFees: exactFees.adding(other.exactFees),
            interest: interest.adding(other.interest), fees: fees.adding(other.fees))
    }
}
public struct DebtPayoffOutcome: Hashable, Sendable {
    public let request: DebtPayoffRequest
    public let payments: [DebtPayoffPayment]
    public let remaining: [ScopedReference<Debt>: Money]
    public let remainingExact: [ScopedReference<Debt>: ExactQuantity]
    public let credits: [ScopedReference<Debt>: ExactQuantity]
    public let completed: Bool
    public let negativeAmortization: Set<ScopedReference<Debt>>
    /// The debts that grew on a payment date outside their pause. A pause keeps accruing by decision.
    public let paymentShortfall: Set<ScopedReference<Debt>>
}
