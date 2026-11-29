public import VeyrandiCore

extension NativeCurrencyConverter {
    public static func conversionIfAvailable(
        _ amount: Money, to target: Currency, rates: [ExchangeRateBasis], today: FinancialDate
    ) -> NativeConversion? {
        do { return try convert(amount, to: target, rates: rates, today: today) } catch { return nil }
    }

    public static func conversionIfAvailable(
        _ amount: Money, to target: Currency, enteredRate: ExactDecimal
    ) -> NativeConversion? {
        do { return try convert(amount, to: target, enteredRate: enteredRate) } catch { return nil }
    }
}

extension NativeConversion {
    public var sixDigitRateText: String? {
        do {
            let policy = try DecimalQuantization(scale: 6)
            return try rate.quantized(using: policy).value.canonicalString
        } catch { return nil }
    }
}
