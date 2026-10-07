import Foundation

struct WorkPayState {
    var gross: ExactQuantity
    var net: ExactQuantity
    var hours: ExactRational = .zero
    var gaps: [String] = []

    init(currency: Currency) {
        gross = MoneyCalculations.quantity(Money(.zero, currency: currency))
        net = gross
    }

    private static let unusedQuantity = DomainValidationError.invalidValue("unused work quantity")

    mutating func include(_ entry: WorkPayEntry, term: PayTerms, context: FinancialCalculationContext) throws {
        let seconds = ExactDecimal(
            value: Decimal(sign: .plus, exponent: -3, significand: Decimal(entry.shift.timing.paidMilliseconds)))
        guard entry.overtimeSeconds <= seconds else { throw DomainValidationError.outOfRange("overtime seconds") }
        let paid = try ExactRational(seconds).divided(by: ExactRational(ExactDecimal("3600")))
        hours = try hours.adding(paid)
        let quantity: ExactRational
        let rate: Money
        switch term.definition.basis {
        case .hourly(let money):
            guard !entry.pieces.isPositive, !entry.fixedPeriods.isPositive else { throw Self.unusedQuantity }
            rate = money
            let overtime = try ExactRational(entry.overtimeSeconds).divided(by: ExactRational(ExactDecimal("3600")))
            quantity = try paid.subtracting(overtime).adding(
                overtime.multiplied(by: ExactRational(term.definition.adjustments.overtimeMultiplier)))
        case .fixed(let money):
            guard entry.fixedPeriods.isPositive else { throw DomainValidationError.invalidValue("fixed pay periods") }
            guard !entry.pieces.isPositive, !entry.overtimeSeconds.isPositive else { throw Self.unusedQuantity }
            rate = money
            quantity = ExactRational(entry.fixedPeriods)
        case .piece(let money, _):
            guard entry.pieces.isPositive else { throw DomainValidationError.invalidValue("piece count") }
            guard !entry.fixedPeriods.isPositive, !entry.overtimeSeconds.isPositive else { throw Self.unusedQuantity }
            rate = money
            quantity = ExactRational(entry.pieces)
        }
        guard let converted = try context.converted(rate) else {
            gaps.append("work pay currency: " + rate.currency.code)
            return
        }
        let amount = try converted.scaled(by: quantity)
        gross = try gross.adding(amount)
        let factor = try ExactRational.one.subtracting(ExactRational(term.definition.adjustments.userDeductionRate))
        net = try net.adding(amount.scaled(by: factor))
    }
}
