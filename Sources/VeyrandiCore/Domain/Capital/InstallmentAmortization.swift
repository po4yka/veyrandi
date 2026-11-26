public struct AmortizationInstallment: Hashable, Sendable {
    public let date: FinancialDate
    public let principal: Money
    public let interest: Money
    public let fees: Money
    public let remainingPrincipal: Money
    public var payment: Money { get throws { try principal.adding(interest).adding(fees) } }
}

extension InstallmentEngine {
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
        guard regular.isPositive else { throw DomainValidationError.invalidValue("installment equal share") }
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

    private static let annuityPowerScale = 60
    private static let maximumRateScale = 12

    private static func annuity(principal: Money, rate: ExactDecimal, periods: Int) throws -> ExactRational {
        if rate.isZero { return try ExactRational(principal.amount).divided(by: CapitalArithmetic.rational(periods)) }
        let one = try UnsignedMagnitude.one.scaledByPowerOfTen(annuityPowerScale)
        var factor = try one.adding(fixedPoint(rate))
        var power = one
        var exponent = periods
        while exponent > 0 {
            if exponent % 2 == 1 { power = try fixedProduct(power, factor, one: one) }
            exponent /= 2
            if exponent > 0 { factor = try fixedProduct(factor, factor, one: one) }
        }
        let growth = try ExactRational(
            representation: RationalRepresentation(
                numerator: SignedMagnitude(magnitude: power, isNegative: false),
                denominator: power.subtracting(one)
            ).reduced())
        return try ExactRational(principal.amount).multiplied(by: ExactRational(rate)).multiplied(by: growth)
    }

    private static func fixedPoint(_ rate: ExactDecimal) throws -> UnsignedMagnitude {
        let parts = rate.canonicalString.split(separator: ".", omittingEmptySubsequences: false)
        let fraction = parts.count == 2 ? String(parts[1]) : ""
        guard fraction.count <= maximumRateScale else {
            throw DomainValidationError.outOfRange("amortization rate scale")
        }
        let padded = fraction + String(repeating: "0", count: annuityPowerScale - fraction.count)
        return UnsignedMagnitude(finiteDecimalDigits: String(parts[0]) + padded)
    }

    private static func fixedProduct(
        _ left: UnsignedMagnitude, _ right: UnsignedMagnitude, one: UnsignedMagnitude
    ) throws -> UnsignedMagnitude {
        let division = try left.multiplied(by: right).quotientAndRemainder(dividingBy: one)
        let isHalfOrMore = try division.remainder.adding(division.remainder) >= one
        return isHalfOrMore ? try division.quotient.adding(.one) : division.quotient
    }
    private static func minMoney(_ first: Money, _ second: Money) -> Money {
        first.amount <= second.amount ? first : second
    }
}
