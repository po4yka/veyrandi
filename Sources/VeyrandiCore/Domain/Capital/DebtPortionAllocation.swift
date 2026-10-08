/// Converts a foreign payment once and allocates the rounded total across its portions.
enum DebtPortionAllocation {
    private static let order: [DebtSettlementPortion] = [.principal, .interest, .fees]

    /// The total converts once to `target` at minor-unit precision (half-even). The rounded total is shared by
    /// largest remainder of the exact portion conversions. Equal remainders go to principal, interest, then fees.
    /// Per-portion half-even rounding gives the same result whenever those roundings already add up to the total.
    static func allocate(
        sources: [DebtSettlementPortion: Money], target: Currency, rate: ExchangeRateBasis?
    ) throws -> [DebtSettlementPortion: Money] {
        guard let rate, rate.pair.destination == target,
            sources.values.allSatisfy({ $0.currency == rate.pair.source })
        else { throw DomainValidationError.currencyMismatch }
        let unit = try ExactDecimal("1").divided(by: pow10(target.minorUnits))
        var remainders: [DebtSettlementPortion: ExactDecimal] = [:]
        var floors: [DebtSettlementPortion: ExactDecimal] = [:]
        var total = ExactDecimal.zero
        var floored = ExactDecimal.zero
        for portion in order {
            guard let source = sources[portion], source.isPositive else { continue }
            let converted = try source.amount.multiplied(by: rate.rate)
            let floor = try CapitalArithmetic.money(ExactRational(converted), currency: target, rounding: .floor).amount
            remainders[portion] = try converted.subtracting(floor)
            floors[portion] = floor
            total = try total.adding(converted)
            floored = try floored.adding(floor)
        }
        var left = try total.rounded(scale: target.minorUnits).subtracting(floored)
        var allocated = floors
        var bumped: Set<DebtSettlementPortion> = []
        while left.isPositive {
            var best: DebtSettlementPortion?
            var bestRemainder = ExactDecimal.zero
            for portion in order where !bumped.contains(portion) {
                guard let remainder = remainders[portion] else { continue }
                if best == nil || remainder > bestRemainder {
                    best = portion
                    bestRemainder = remainder
                }
            }
            guard let best else { throw DomainValidationError.invalidValue("converted coverage") }
            allocated[best] = try (allocated[best] ?? .zero).adding(unit)
            bumped.insert(best)
            left = try left.subtracting(unit)
        }
        return allocated.mapValues { Money($0, currency: target) }
    }

    private static func pow10(_ scale: Int) throws -> ExactDecimal {
        try ExactDecimal("1" + String(repeating: "0", count: scale))
    }
}
