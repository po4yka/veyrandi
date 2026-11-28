public import VeyrandiCore

extension NativeBudgetAnalysis {
    public static func evaluateIfAvailable(
        _ plan: BudgetPlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeBudgetEvaluation? {
        do { return try evaluate(plan, read: read, cutoff: cutoff, rates: rates) } catch { return nil }
    }

    public static func displayAmountIfAvailable(_ quantity: ExactQuantity) -> QuantizedMoney? {
        do { return try displayAmount(quantity) } catch { return nil }
    }
}

extension NativeBudgetEnvelopeAnalysis {
    public static func envelopesIfAvailable(
        _ plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, cutoff: FinancialDate,
        rates: [ExchangeRateBasis]
    ) -> [NativeBudgetEnvelopeFigures]? {
        do { return try envelopes(plan, period: period, read: read, cutoff: cutoff, rates: rates) } catch {
            return nil
        }
    }
}

extension NativeBudgetEnvelopeFigures {
    public var overAmount: Money? { remaining?.negatedIfRepresentable }
}

extension NativeBudgetPreparation {
    public static func envelopeMinimumsIfAvailable(_ input: NativeBudgetInput) -> [EntityID<BudgetRule>: Money]? {
        do { return try envelopeMinimums(input) } catch { return nil }
    }
}

extension NativeBudgetInput {
    public static func editingIfAvailable(_ original: BudgetPlan) -> NativeBudgetInput? {
        do { return try NativeBudgetInput(editing: original) } catch { return nil }
    }

    public func startingFreshReviewIfAvailable() -> NativeBudgetInput? {
        do { return try startingFreshReview() } catch { return nil }
    }
}

extension Money {
    public static func totalIfRepresentable(_ values: some Sequence<Money>, currency: Currency) -> Money? {
        do { return try values.reduce(Money(.zero, currency: currency)) { try $0.adding($1) } } catch { return nil }
    }
}
