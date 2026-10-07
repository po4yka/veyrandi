public struct InstallmentLine: Hashable, Sendable {
    public let date: FinancialDate
    public let principal: Money
    public let interest: Money
    public let fees: Money
    public var total: Money { get throws { try principal.adding(interest).adding(fees) } }
}

public enum InstallmentEngine {
    public static func schedule(
        purchase: Money, dates: [FinancialDate],
        interest: [Money] = [], fees: [Money] = []
    ) throws -> [InstallmentLine] {
        try purchase.requirePositive()
        try purchase.requireEntryPrecision()
        guard !dates.isEmpty, dates.count <= 4096, dates == dates.sorted(), Set(dates).count == dates.count else {
            throw DomainValidationError.invalidValue("installment dates")
        }
        guard interest.isEmpty || interest.count == dates.count else {
            throw DomainValidationError.invalidValue("installment interest")
        }
        guard fees.isEmpty || fees.count == dates.count else {
            throw DomainValidationError.invalidValue("installment fees")
        }
        let equal = try CapitalArithmetic.money(
            ExactRational(purchase.amount).divided(by: CapitalArithmetic.rational(dates.count)),
            currency: purchase.currency, rounding: .floor)
        guard !equal.isZero else { throw DomainValidationError.invalidValue("installment equal share") }
        var allocated = Money(.zero, currency: purchase.currency)
        return try dates.enumerated().map { index, date in
            let principal = index == dates.count - 1 ? try purchase.subtracting(allocated) : equal
            allocated = try allocated.adding(principal)
            let lineInterest = try charge(interest, at: index, currency: purchase.currency)
            let lineFees = try charge(fees, at: index, currency: purchase.currency)
            return InstallmentLine(date: date, principal: principal, interest: lineInterest, fees: lineFees)
        }
    }

    private static func charge(_ values: [Money], at index: Int, currency: Currency) throws -> Money {
        guard !values.isEmpty else { return Money(.zero, currency: currency) }
        let value = values[index]
        try value.require(currency: currency)
        try PlanningValidation.nonnegative(value)
        try value.requireEntryPrecision()
        return value
    }
}
