public import VeyrandiCore

extension NativeStoryMonth {
    public static func ifValid(year: Int, month: Int) -> NativeStoryMonth? {
        do { return try NativeStoryMonth(year: year, month: month) } catch { return nil }
    }

    public var previousIfAvailable: NativeStoryMonth? {
        do { return try previous() } catch { return nil }
    }

    public var periodIfAvailable: FinancialDateRange? {
        do { return try period } catch { return nil }
    }

    public func adjacentIfAvailable(step: Int) -> NativeStoryMonth? {
        do { return try step < 0 ? previous() : next() } catch { return nil }
    }

    public func coveredPeriodIfAvailable(today: FinancialDate) -> FinancialDateRange? {
        do { return try coveredPeriod(today: today) } catch { return nil }
    }

    public func isCompleteIfAvailable(today: FinancialDate) -> Bool {
        do { return try isComplete(today: today) } catch { return false }
    }
}

extension NativeMonthStoryCalculation {
    public static func makeIfAvailable(report: FinancialReport, today: FinancialDate) -> NativeMonthStory? {
        do { return try make(report: report, today: today) } catch { return nil }
    }
}

extension NativeFinancialReport {
    public static func calculateIfAvailable(
        read: FinancialEngineRead, period: FinancialDateRange, cutoff: FinancialDate,
        reportingCurrency: Currency, rates: [ExchangeRateBasis]
    ) -> FinancialReport? {
        do {
            return try calculate(
                read: read, query: .init(period: period), cutoff: cutoff,
                reportingCurrency: reportingCurrency, rates: rates
            ).value
        } catch { return nil }
    }
}
