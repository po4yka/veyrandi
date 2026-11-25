enum ActualClaimCap {
    static func isWithin(_ claim: ExactRational, limit: Money) throws -> Bool {
        let policy = try DecimalQuantization(scale: limit.currency.minorUnits)
        return try claim.quantized(using: policy).value <= limit.amount
    }
}
