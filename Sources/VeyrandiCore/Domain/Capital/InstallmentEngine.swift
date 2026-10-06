public struct InstallmentLine: Hashable, Sendable {
    public let date: FinancialDate
    public let principal: Money
    public let charges: Money
    public var total: Money { get throws { try principal.adding(charges) } }
}

public enum InstallmentEngine {
    public static func schedule(
        purchase: Money, dates: [FinancialDate], charges: [Money] = []
    ) throws -> [InstallmentLine] {
        try purchase.requirePositive()
        try purchase.requireEntryPrecision()
        guard !dates.isEmpty, dates.count <= 4096, dates == dates.sorted(), Set(dates).count == dates.count else {
            throw DomainValidationError.invalidValue("installment dates")
        }
        guard charges.isEmpty || charges.count == dates.count else {
            throw DomainValidationError.invalidValue("installment charges")
        }
        let equal = try CapitalArithmetic.money(
            ExactRational(purchase.amount).divided(by: CapitalArithmetic.rational(dates.count)),
            currency: purchase.currency, rounding: .floor)
        var allocated = Money(.zero, currency: purchase.currency)
        return try dates.enumerated().map { index, date in
            let principal = index == dates.count - 1 ? try purchase.subtracting(allocated) : equal
            allocated = try allocated.adding(principal)
            let charge = charges.isEmpty ? Money(.zero, currency: purchase.currency) : charges[index]
            try charge.require(currency: purchase.currency)
            try PlanningValidation.nonnegative(charge)
            return InstallmentLine(date: date, principal: principal, charges: charge)
        }
    }
}
