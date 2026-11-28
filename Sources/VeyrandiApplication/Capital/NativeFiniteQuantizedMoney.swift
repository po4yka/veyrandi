public import VeyrandiCore

extension ExactQuantity {
    public var finiteQuantizedMoney: QuantizedMoney? {
        guard case .money = unit else { return nil }
        do {
            return try MoneyCalculations.quantize(self, using: .finest)
        } catch {
            return nil
        }
    }
}
