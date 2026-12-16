import VeyrandiCore

enum NativeDerivedRate {
    private static let scales = 12...30

    static func basis(
        from amount: Money, to result: Money, on date: FinancialDate, source: String
    ) throws -> ExchangeRateBasis? {
        try amount.requirePositive()
        try result.requirePositive()
        let exact = try ExactRational(result.amount).divided(by: ExactRational(amount.amount))
        for scale in scales {
            let value = try exact.quantized(using: DecimalQuantization(scale: scale)).value
            guard value.isPositive else { continue }
            let rate = try ExchangeRateBasis(
                pair: .init(source: amount.currency, destination: result.currency), rate: value,
                provenance: .init(source: source, date: date, manualOverride: true))
            if try MoneyCalculations.converted(amount, using: rate).money == result { return rate }
        }
        return nil
    }
}
