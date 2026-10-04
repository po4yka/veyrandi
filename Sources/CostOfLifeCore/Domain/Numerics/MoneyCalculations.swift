public enum MoneyCalculations {
    public static func quantity(_ money: Money) -> ExactQuantity {
        ExactQuantity(value: ExactRational(money.amount), unit: .money(money.currency))
    }

    public static func quotient(_ money: Money, by divisor: ExactDecimal) throws -> ExactQuantity {
        ExactQuantity(
            value: try ExactRational(money.amount).divided(by: ExactRational(divisor)),
            unit: .money(money.currency))
    }

    public static func convert(_ money: Money, using rate: ExchangeRateBasis) throws -> ExactQuantity {
        try money.require(currency: rate.pair.source)
        return ExactQuantity(
            value: try ExactRational(money.amount).multiplied(by: ExactRational(rate.rate)),
            unit: .money(rate.pair.destination))
    }

    public static func quantize(_ quantity: ExactQuantity, using policy: DecimalQuantization) throws -> QuantizedMoney {
        guard case .money(let currency) = quantity.unit else {
            throw DomainValidationError.invalidValue("money quantity required")
        }
        let quantization = try quantity.value.quantized(using: policy)
        return QuantizedMoney(money: Money(quantization.value, currency: currency), quantization: quantization)
    }

    public static func converted(
        _ money: Money, using rate: ExchangeRateBasis, policy: DecimalQuantization? = nil
    ) throws -> QuantizedMoney {
        let selectedPolicy = try policy ?? DecimalQuantization(scale: rate.pair.destination.minorUnits)
        let result = try quantize(convert(money, using: rate), using: selectedPolicy)
        return QuantizedMoney(money: result.money, quantization: result.quantization, exchangeRate: rate)
    }
}
