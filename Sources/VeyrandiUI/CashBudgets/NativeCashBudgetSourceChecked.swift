#if os(iOS)
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeCashBudgetSource {
        static func checked(plan: BudgetPlan, target: FundingTarget, category: VeyrandiCore.Category) -> Self? {
            do {
                return try Self(plan: plan, target: target, category: category)
            } catch {
                NativeFailureLog.record("cash budget source", error)
                return nil
            }
        }
    }

    extension NativeBudgetAnalysis {
        static func recordedEvaluation(
            _ plan: BudgetPlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
        ) -> NativeBudgetEvaluation? {
            do {
                return try evaluate(plan, read: read, cutoff: cutoff, rates: rates)
            } catch {
                NativeFailureLog.record("budget evaluation", error)
                return nil
            }
        }
    }
#endif
