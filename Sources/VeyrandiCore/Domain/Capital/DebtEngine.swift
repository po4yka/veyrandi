import Foundation

public enum DebtSettlementPortion: Hashable, Sendable { case principal, interest, fees }

public struct DebtActualPart: Hashable, Sendable {
    public let component: ScopedReference<EventComponent>
    public let actualMoney: Money
    public let portion: DebtSettlementPortion?
    public init(
        component: ScopedReference<EventComponent>, actualMoney: Money, portion: DebtSettlementPortion? = nil
    ) throws {
        try actualMoney.requirePositive()
        self.component = component
        self.actualMoney = actualMoney
        self.portion = portion
    }
}

public struct DatedDebtSettlement: Hashable, Sendable {
    public let settlement: DebtSettlement
    public let date: FinancialDate
    public let actualParts: [DebtActualPart]
    /// The reviewed reason of a waiver.
    public let reason: String?
    /// The reviewed reason of a reversal. The settlement then has no financial effect.
    public let reversalReason: String?
    public init(
        _ settlement: DebtSettlement, date: FinancialDate, actualParts: [DebtActualPart] = [],
        reason: String? = nil, reversalReason: String? = nil
    ) {
        self.settlement = settlement
        self.reason = reason
        self.reversalReason = reversalReason
        self.date = date
        self.actualParts = actualParts
    }
}

public enum DebtAccrualPolicy: Hashable, Sendable { case datedTerms, interestFree }

/// A fee charged to the debt after its opening. Fees earn no interest, so a charge never splits an accrual segment.
public struct DatedDebtFee: Hashable, Sendable {
    public let date: FinancialDate
    public let amount: Money
    public init(date: FinancialDate, amount: Money) throws {
        try PlanningValidation.nonnegative(amount)
        try amount.requireEntryPrecision()
        self.date = date
        self.amount = amount
    }
}

public struct DebtCalculationRecords: Hashable, Sendable {
    public let terms: [DebtTerms]
    public let settlements: [DatedDebtSettlement]
    public let events: [LedgerEvent]
    public let fees: [DatedDebtFee]
    public init(
        terms: [DebtTerms] = [], settlements: [DatedDebtSettlement] = [], events: [LedgerEvent] = [],
        fees: [DatedDebtFee] = []
    ) {
        self.terms = terms
        self.settlements = settlements
        self.events = events
        self.fees = fees
    }
}
public struct DebtCalculationPolicy: Hashable, Sendable {
    public let dayCount: DepositDayCount
    public let accrual: DebtAccrualPolicy
    public let initialFees: Money?
    public init(
        dayCount: DepositDayCount = .actual365, accrual: DebtAccrualPolicy = .datedTerms,
        initialFees: Money? = nil
    ) {
        self.dayCount = dayCount
        self.accrual = accrual
        self.initialFees = initialFees
    }
}

public struct DebtCalculationInput: Hashable, Sendable {
    public let debt: Debt
    public let opened: FinancialDate
    public let terms: [DebtTerms]
    public let settlements: [DatedDebtSettlement]
    public let events: [LedgerEvent]
    public let fees: [DatedDebtFee]
    public let accrualPolicy: DebtAccrualPolicy
    public let dayCount: DepositDayCount
    public let initialFees: Money
    public init(
        debt: Debt, opened: FinancialDate, records: DebtCalculationRecords = .init(),
        policy: DebtCalculationPolicy = .init()
    ) throws {
        self.debt = debt
        self.opened = opened
        terms = records.terms
        settlements = records.settlements
        events = records.events
        fees = records.fees
        dayCount = policy.dayCount
        accrualPolicy = policy.accrual
        initialFees = policy.initialFees ?? Money(.zero, currency: debt.definition.principal.currency)
        try initialFees.require(currency: debt.definition.principal.currency)
        try PlanningValidation.nonnegative(initialFees)
        try initialFees.requireEntryPrecision()
    }
}

public struct DebtPosition: Hashable, Sendable {
    public let input: DebtCalculationInput
    public let principal: ExactQuantity
    public let interest: ExactQuantity
    public let fees: ExactQuantity
    /// Cash paid above the owed principal, interest or fees. Each of those portions is clamped at zero.
    public let overpayment: ExactQuantity
    public let paid: ExactQuantity
    public let waived: ExactQuantity
    public let writtenOff: ExactQuantity
}

public enum DebtEngine {
    public static func evaluate(
        _ input: DebtCalculationInput, context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<DebtPosition> {
        try context.requireCurrent(currentBasis)
        let captured = try context.capturing(DebtInputCapture.inputs(input))
        try input.debt.metadata.require(spaceID: context.basis.spaceID)
        try DebtCalculationValidation.validateScope(input, space: context.basis.spaceID)
        let identity = input.debt.id.rawValue.uuidString
        guard input.debt.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: captured, formula: "debt-position", value: nil, gaps: ["inactive debt: \(identity)"])
        }
        guard input.opened <= context.cutoff else {
            return try FinancialCalculationResult(
                context: captured, formula: "debt-position", value: nil, gaps: ["debt not yet open: \(identity)"])
        }
        guard input.opened.days(to: context.cutoff) <= 36600 else {
            throw DomainValidationError.outOfRange("debt horizon")
        }
        try DebtCalculationValidation.validateRecords(input)
        let value = try DebtCalculationState(input: input).position(at: context.cutoff)
        return try FinancialCalculationResult(context: captured, formula: "debt-position", value: value)
    }
}
