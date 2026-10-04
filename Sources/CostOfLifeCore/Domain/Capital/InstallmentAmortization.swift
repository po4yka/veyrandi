public struct AmortizationInstallment: Hashable, Sendable {
    public let date: FinancialDate
    public let principal: Money
    public let interest: Money
    public let fees: Money
    public let remainingPrincipal: Money
    public var payment: Money { get throws { try principal.adding(interest).adding(fees) } }
}

extension InstallmentEngine {
    /// The supplied rate is effective per payment period, not an inferred annual APR.
    public static func amortization(
        principal: Money, periodRate: ExactDecimal, dates: [FinancialDate],
        fees: [Money] = []
    ) throws -> [AmortizationInstallment] {
        try principal.requirePositive()
        try principal.requireEntryPrecision()
        guard !periodRate.isNegative, !dates.isEmpty, dates.count <= 4096,
            dates == dates.sorted(), Set(dates).count == dates.count,
            fees.isEmpty || fees.count == dates.count
        else {
            throw DomainValidationError.outOfRange("amortization periods")
        }
        let exactPayment = try annuity(principal: principal, rate: periodRate, periods: dates.count)
        let regular = try CapitalArithmetic.money(exactPayment, currency: principal.currency)
        var balance = principal
        var lines: [AmortizationInstallment] = []
        for (index, date) in dates.enumerated() {
            let interest = try balance.multiplied(by: periodRate).rounded()
            let total = try balance.adding(interest)
            let payment = index == dates.count - 1 ? total : minMoney(regular, total)
            let repaid = try payment.subtracting(interest)
            guard !repaid.isNegative else { throw DomainValidationError.invalidValue("negative amortization") }
            balance = try balance.subtracting(repaid)
            let fee = fees.isEmpty ? Money(.zero, currency: principal.currency) : fees[index]
            try fee.require(currency: principal.currency)
            try PlanningValidation.nonnegative(fee)
            try fee.requireEntryPrecision()
            lines.append(
                AmortizationInstallment(
                    date: date, principal: repaid, interest: interest,
                    fees: fee, remainingPrincipal: balance))
        }
        return lines
    }

    private static func annuity(principal: Money, rate: ExactDecimal, periods: Int) throws -> ExactRational {
        if rate.isZero { return try ExactRational(principal.amount).divided(by: CapitalArithmetic.rational(periods)) }
        let increment = try ExactRational.one.adding(ExactRational(rate))
        var power = ExactRational.one
        var factor = increment
        var exponent = periods
        while exponent > 0 {
            if exponent % 2 == 1 { power = try power.multiplied(by: factor) }
            exponent /= 2
            if exponent > 0 { factor = try factor.multiplied(by: factor) }
        }
        return try ExactRational(principal.amount).multiplied(by: ExactRational(rate))
            .multiplied(by: power).divided(by: power.subtracting(.one))
    }
    private static func minMoney(_ first: Money, _ second: Money) -> Money {
        first.amount <= second.amount ? first : second
    }
}
