public import VeyrandiCore

extension NativeAnalyticsScope {
    public static func ifValid(
        range: NativeAnalyticsRange, containing day: FinancialDate, firstWeekday: Int
    ) -> NativeAnalyticsScope? {
        do {
            return try NativeAnalyticsScope(range: range, containing: day, firstWeekday: firstWeekday)
        } catch { return nil }
    }
}

extension NativeAnalyticsBounds {
    public static func ifAvailable(read: FinancialEngineRead, today: FinancialDate) -> NativeAnalyticsBounds? {
        do { return try NativeAnalyticsBounds(read: read, today: today) } catch { return nil }
    }

    public func scopesIfAvailable(range: NativeAnalyticsRange, firstWeekday: Int) -> [NativeAnalyticsScope]? {
        do { return try scopes(range: range, firstWeekday: firstWeekday) } catch { return nil }
    }
}

extension ExactQuantity {
    public var negatedIfRepresentable: ExactQuantity? {
        do { return try ExactQuantity(value: .zero, unit: unit).subtracting(self) } catch { return nil }
    }
}

extension NativeSubscriptionPlan {
    public static func ifAvailable(
        plans: [SubscriptionPlan], today: FinancialDate, reportingCurrency: Currency?
    ) -> NativeSubscriptionPlan? {
        do { return try make(plans: plans, today: today, reportingCurrency: reportingCurrency) } catch { return nil }
    }
}

extension NativePurchaseReviews {
    public static func dueIfAvailable(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) -> [NativeReviewablePurchase]? {
        do {
            return try due(
                ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today)
        } catch { return nil }
    }
}
