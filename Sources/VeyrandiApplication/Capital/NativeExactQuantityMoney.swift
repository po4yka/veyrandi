public import VeyrandiCore

extension ExactQuantity {
    public var quantizedMoney: QuantizedMoney? {
        guard case .money(let currency) = unit else { return nil }
        do {
            return try MoneyCalculations.quantize(self, using: currency.quantization)
        } catch {
            return nil
        }
    }
}
