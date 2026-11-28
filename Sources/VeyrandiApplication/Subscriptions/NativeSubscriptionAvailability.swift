public import VeyrandiCore

extension NativeSubscriptionEditing {
    public static func applyStartIfAvailable(
        _ original: SubscriptionPlan, from choice: NativeSubscriptionApplyFrom, chosen: FinancialDate,
        today: FinancialDate
    ) -> FinancialDate? {
        do {
            return try applyStart(original, from: choice, chosen: chosen, today: today)
        } catch {
            return nil
        }
    }
}

extension NativeSubscriptionStatus {
    public static func nextChargeIfAvailable(_ plan: SubscriptionPlan, after day: FinancialDate) -> FinancialDate? {
        do {
            return try nextCharge(plan, after: day)
        } catch {
            return nil
        }
    }
}

extension NativeSubscriptionMonthShare {
    public static func calculateIfAvailable(
        read: FinancialEngineRead, today: FinancialDate, currency: Currency, rates: [ExchangeRateBasis],
        averageMonth: ExactQuantity
    ) -> NativeSubscriptionMonthShare? {
        do {
            return try calculate(
                read: read, today: today, currency: currency, rates: rates, averageMonth: averageMonth)
        } catch {
            return nil
        }
    }
}
