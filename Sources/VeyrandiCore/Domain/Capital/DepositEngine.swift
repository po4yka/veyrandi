import Foundation

public struct DepositCashFlow: Hashable, Sendable {
    public let date: FinancialDate
    public let money: Money
    public init(date: FinancialDate, money: Money) throws {
        try money.requireNonzero()
        self.date = date
        self.money = money
    }
}

public struct DepositCalculationInput: Hashable, Sendable {
    public let agreement: DepositAgreement
    public let opened: FinancialDate
    public let maturity: FinancialDate
    public let terms: [DepositTerms]
    public let cashFlows: [DepositCashFlow]
    /// The ledger events that hold the received interest components that the agreement links.
    public let events: [LedgerEvent]
    public init(
        agreement: DepositAgreement, opened: FinancialDate, maturity: FinancialDate,
        terms: [DepositTerms], cashFlows: [DepositCashFlow] = [], events: [LedgerEvent] = []
    ) throws {
        guard cashFlows.count <= 4096 else { throw DomainValidationError.outOfRange("deposit cash flows") }
        guard opened < maturity, cashFlows.allSatisfy({ $0.date >= opened && $0.date <= maturity }) else {
            throw DomainValidationError.outOfRange("deposit maturity")
        }
        self.agreement = agreement
        self.opened = opened
        self.maturity = maturity
        self.terms = terms
        self.cashFlows = cashFlows
        self.events = events
    }
}

public struct DepositScenario: Hashable, Sendable {
    public let input: DepositCalculationInput
    public let earlyClose: Bool
    public let principal: ExactQuantity
    public let grossInterest: ExactQuantity
    public let userTax: ExactQuantity
    public let earlyFee: ExactQuantity
    public let terminal: ExactQuantity
}

public enum DepositEngine {
    public static func evaluate(
        _ input: DepositCalculationInput, context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis,
        closeEarly: Bool = false
    ) throws -> FinancialCalculationResult<DepositScenario> {
        try context.requireCurrent(currentBasis)
        try input.agreement.metadata.require(spaceID: context.basis.spaceID)
        try CapitalArithmetic.scoped(input.terms, space: context.basis.spaceID)
        try input.agreement.validateReceivedInterest(
            input.events, within: FinancialDateRange(start: input.opened, end: input.maturity))
        let end = min(context.cutoff, input.maturity)
        let captured = try context.capturing(DepositInputCapture.inputs(input, closeEarly: closeEarly))
        let identity = input.agreement.id.rawValue.uuidString
        guard input.agreement.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: captured, formula: "deposit-accrual", value: nil, gaps: ["inactive deposit: \(identity)"])
        }
        guard input.opened <= end else {
            return try FinancialCalculationResult(
                context: captured, formula: "deposit-accrual", value: nil, gaps: ["deposit not yet open: \(identity)"])
        }
        guard input.opened.days(to: end) <= 36600 else {
            throw DomainValidationError.outOfRange("deposit horizon")
        }
        let state = try DepositCalculationState(input: input, end: end, closeEarly: closeEarly)
        return try FinancialCalculationResult(context: captured, formula: "deposit-accrual", value: state.evaluate())
    }
}
