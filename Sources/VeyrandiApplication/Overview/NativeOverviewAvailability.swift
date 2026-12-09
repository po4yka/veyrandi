public import VeyrandiCore

extension Money {
    public static func ifValid(_ text: String, currency: Currency) -> Money? {
        do { return try Money(text, currency: currency) } catch { return nil }
    }
}

extension ExactDecimal {
    public static func ifValid(_ text: String) -> ExactDecimal? {
        do { return try ExactDecimal(text) } catch { return nil }
    }
}

extension NativeOverviewProjection {
    public static func chartCategoriesIfAvailable(_ categories: [NativeOverviewCategory])
        -> [NativeOverviewCategory]?
    {
        do { return try chartCategories(categories) } catch { return nil }
    }

    public static func upcomingTotalsIfAvailable(_ items: [NativeOverviewUpcoming]) -> [Money]? {
        do { return try upcomingTotals(items) } catch { return nil }
    }
}

extension NativePlannedCalendar {
    public static func runwayIfAvailable(in book: LedgerBook, today: FinancialDate) -> [NativePlannedDay]? {
        do { return try runway(in: book, today: today) } catch { return nil }
    }
}

extension NativeDebtPaymentTimeline {
    public static func nextIfAvailable(
        of plans: [DebtPlan], read: FinancialEngineRead, cutoff: FinancialDate
    ) -> NativeDebtPaymentStep? {
        do { return try next(of: plans, read: read, cutoff: cutoff) } catch { return nil }
    }
}

extension NativeOverviewScope {
    public func accepts(_ read: FinancialEngineRead) -> Bool {
        do {
            try require(read)
            return true
        } catch { return false }
    }
}
