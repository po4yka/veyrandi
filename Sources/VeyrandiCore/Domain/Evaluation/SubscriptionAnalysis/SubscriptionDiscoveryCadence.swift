extension SubscriptionDiscovery {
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
