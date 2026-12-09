#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeInvestmentOpening {
        static func entered(quantity: ExactDecimal, ownershipPercent: ExactDecimal, cost: Money?) -> Self? {
            do {
                return try Self(quantity: quantity, ownershipPercent: ownershipPercent, cost: cost)
            } catch {
                return nil
            }
        }
    }

    enum NativeMoneyProjection {
        static func quantized(_ quantity: ExactQuantity, stage: String) -> QuantizedMoney? {
            guard case .money(let currency) = quantity.unit else { return nil }
            do {
                return try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits))
            } catch {
                NativeFailureLog.record(stage, error)
                return nil
            }
        }
    }
#endif
