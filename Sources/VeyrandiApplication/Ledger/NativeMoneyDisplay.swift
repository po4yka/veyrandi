public import VeyrandiCore

public enum NativeMoneyDisplay {
    public static func displayAmount(_ quantity: ExactQuantity) throws -> QuantizedMoney {
        guard case .money(let currency) = quantity.unit else {
            throw DomainValidationError.invalidValue("budget display quantity")
        }
        return try MoneyCalculations.quantize(quantity, using: DecimalQuantization(scale: currency.minorUnits))
    }

    public static func displayAmountIfAvailable(_ quantity: ExactQuantity) -> QuantizedMoney? {
        do { return try displayAmount(quantity) } catch { return nil }
    }
}
