extension SubscriptionDiscovery {
    /// The cadence of all dates, or else the cadence of the longest run of them that has one. A one-off purchase of
    /// a similar size sits in the same amount cluster and breaks the cadence of the whole series. The run must hold
    /// more than half of the dates and at least three, so that three coincidentally spaced purchases of an irregular
    /// shopper are no subscription.
    static func dominantCadence(
        _ dates: [FinancialDate]
    ) -> (cadence: SubscriptionCadence, dates: [FinancialDate])? {
        if let whole = cadence(dates) { return (whole, dates) }
        let required = max(3, dates.count / 2 + 1)
        let byIndex = Dictionary(uniqueKeysWithValues: dates.map { (GregorianDay.index($0), $0) })
        let byMonth = Dictionary(grouping: dates, by: monthNumber)
        var best: [FinancialDate] = []
        for (position, first) in dates.enumerated() where dates.count - position >= max(required, best.count + 1) {
            for second in dates[(position + 1)...] {
                for run in [
                    dayRun(first, second, byIndex: byIndex), monthRun(first, second, byMonth: byMonth),
                ] where run.count > best.count {
                    best = run
                }
            }
        }
        guard best.count >= required, let found = cadence(best) else { return nil }
        return (found, best)
    }

    /// The dates that follow `first` and `second` at the same distance in days.
    private static func dayRun(
        _ first: FinancialDate, _ second: FinancialDate, byIndex: [Int: FinancialDate]
    ) -> [FinancialDate] {
        let step = first.days(to: second)
        var run = [first, second]
        while let next = byIndex[GregorianDay.index(run[run.count - 1]) + step] {
            run.append(next)
        }
        return run
    }

    /// The dates that continue `first` and `second` in the same number of months while the whole run keeps a cadence.
    private static func monthRun(
        _ first: FinancialDate, _ second: FinancialDate, byMonth: [Int: [FinancialDate]]
    ) -> [FinancialDate] {
        let months = monthNumber(second) - monthNumber(first)
        var run = [first, second]
        guard months > 0 else { return run }
        while let next = byMonth[monthNumber(run[run.count - 1]) + months]?.first(where: {
            cadence(run + [$0]) != nil
        }) {
            run.append(next)
        }
        return run
    }

    private static func monthNumber(_ date: FinancialDate) -> Int { date.year * 12 + date.month }
}
