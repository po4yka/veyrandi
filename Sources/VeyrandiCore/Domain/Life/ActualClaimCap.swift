/// The cap that bill settlements and business allocations share when they claim one actual component.
enum ActualClaimCap {
    /// True when the aggregate native claim, quantized to the limit currency's minor units with half-even
    /// rounding, does not exceed the limit. The caller keeps the exact claim so later claims add exactly.
    static func isWithin(_ claim: ExactRational, limit: Money) throws -> Bool {
        let policy = try DecimalQuantization(scale: limit.currency.minorUnits)
        return try claim.quantized(using: policy).value <= limit.amount
    }
}
