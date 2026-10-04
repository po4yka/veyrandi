public struct QuantizedMoney: Hashable, Sendable {
    public let money: Money
    public let quantization: QuantizedDecimal
    public let exchangeRate: ExchangeRateBasis?

    init(money: Money, quantization: QuantizedDecimal, exchangeRate: ExchangeRateBasis? = nil) {
        self.money = money
        self.quantization = quantization
        self.exchangeRate = exchangeRate
    }
}
