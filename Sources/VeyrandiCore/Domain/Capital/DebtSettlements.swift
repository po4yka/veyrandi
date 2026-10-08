public enum DebtSettlementKind: Hashable, Sendable {
    case payment(ScopedReference<EventComponent>)
    case waiver
    case writeOff
}

public struct DebtSettlementAmounts: Hashable, Sendable {
    public let principal: Money
    public let interest: Money
    public let fees: Money
    public let actualMoney: Money?
    public let exchangeRate: ExchangeRateBasis?

    public init(
        principal: Money, interest: Money, fees: Money, actualMoney: Money? = nil,
        exchangeRate: ExchangeRateBasis? = nil
    ) throws {
        for money in [principal, interest, fees] {
            try PlanningValidation.nonnegative(money)
            try money.requireEntryPrecision()
        }
        let total = try principal.adding(interest).adding(fees)
        try total.requirePositive()
        if let actualMoney {
            try actualMoney.requirePositive()
            try actualMoney.requireEntryPrecision()
            try PlanningValidation.conversion(source: actualMoney, target: total, rate: exchangeRate)
        } else if exchangeRate != nil {
            throw DomainValidationError.invalidValue("noncash settlement exchange basis")
        }
        self.principal = principal
        self.interest = interest
        self.fees = fees
        self.actualMoney = actualMoney
        self.exchangeRate = exchangeRate
    }
}

public struct DebtSettlement: DomainEntity, Hashable, Sendable {
    public static let stableTag = "DebtSettlement"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let debt: ScopedReference<Debt>
    public let kind: DebtSettlementKind
    public let amounts: DebtSettlementAmounts

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, debt: ScopedReference<Debt>,
        kind: DebtSettlementKind, amounts: DebtSettlementAmounts
    ) throws {
        try debt.require(spaceID: metadata.spaceID)
        if case .payment(let reference) = kind {
            try reference.require(spaceID: metadata.spaceID)
            guard amounts.actualMoney != nil else {
                throw DomainValidationError.missingReference("settlement actual money")
            }
        } else if amounts.actualMoney != nil {
            throw DomainValidationError.invalidValue("noncash settlement actual")
        }
        self.id = id
        self.metadata = metadata
        self.debt = debt
        self.kind = kind
        self.amounts = amounts
    }
}

public struct StatementBasis: Hashable, Sendable {
    public let period: FinancialDateRange
    public let dueDate: FinancialDate
    public let balance: Money
    public let minimumPayment: Money

    public init(period: FinancialDateRange, dueDate: FinancialDate, balance: Money, minimumPayment: Money) throws {
        try PlanningValidation.nonnegative(minimumPayment)
        guard dueDate >= period.end else { throw DomainValidationError.outOfRange("statement due date") }
        guard balance.currency == minimumPayment.currency else { throw DomainValidationError.currencyMismatch }
        try balance.requireEntryPrecision()
        try minimumPayment.requireEntryPrecision()
        // The balance is signed: `debt = max(-balance, 0)`, and the minimum payment cannot exceed what is owed.
        let debt = try balance.isNegative ? balance.negated() : Money(.zero, currency: balance.currency)
        guard minimumPayment.amount <= debt.amount else {
            throw DomainValidationError.outOfRange("statement minimum payment")
        }
        self.period = period
        self.dueDate = dueDate
        self.balance = balance
        self.minimumPayment = minimumPayment
    }
}

public struct CardStatement: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CardStatement"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let accountUnit: ScopedReference<AccountUnit>
    public let repaymentTarget: ScopedReference<FundingTarget>?
    public let basis: StatementBasis

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, accountUnit: ScopedReference<AccountUnit>,
        repaymentTarget: ScopedReference<FundingTarget>? = nil, basis: StatementBasis
    ) throws {
        try accountUnit.require(spaceID: metadata.spaceID)
        try repaymentTarget?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.accountUnit = accountUnit
        self.repaymentTarget = repaymentTarget
        self.basis = basis
    }
}
