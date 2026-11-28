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

    enum NativeCapitalReading {
        static func evaluation(
            _ source: InvestmentHoldingPlan, read: FinancialEngineRead, cutoff: FinancialDate
        ) -> InvestmentEvaluation? {
            do {
                return try InvestmentEngine.evaluate(source, read: read, cutoff: cutoff, at: Date())
            } catch {
                NativeFailureLog.record("investment evaluation", error)
                return nil
            }
        }

        static func openingValues(_ source: InvestmentHoldingPlan) -> NativeInvestmentOpeningValues? {
            do {
                return try NativeInvestmentOpeningPreparation.originalValues(source)
            } catch {
                NativeFailureLog.record("investment opening values", error)
                return nil
            }
        }

        static func priceInput(
            _ asset: InvestmentAsset, cutoff: FinancialDate, editing: PriceObservation?
        ) -> NativeInvestmentPriceInput? {
            do {
                return try NativeInvestmentPriceInput(source: asset, cutoff: cutoff, editing: editing)
            } catch {
                NativeFailureLog.record("investment price input", error)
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
