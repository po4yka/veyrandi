import VeyrandiCore

enum NativeOverviewCapitalProjection {
    static func calculate(
        read: FinancialEngineRead, query: NativeOverviewQuery, report: FinancialReport
    ) throws -> NativeOverviewCapital {
        let current = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: query.today)
        let selectedDay = min(query.period.end, query.today)
        let selected = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: selectedDay)
        let start = try query.period.start.adding(days: -1)
        let baseline = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: start)
        let change = try query.period.start > query.today ? nil : difference(selected.netWorth, baseline.netWorth)
        let cash = report.flowTotalsComplete && selectedDay >= query.period.start ? report.totals.savings : nil
        let stableCapital = selected.quantities == baseline.quantities && selected.debts == baseline.debts
        let valuation = try stableCapital ? difference(change, cash) : nil
        var gaps = current.gaps
        if change == nil { gaps.append("overview month opening basis unavailable") }
        if !stableCapital { gaps.append("overview valuation attribution unavailable") }
        return try .init(
            asOf: query.today, assets: current.positions(liabilities: false),
            liabilities: current.positions(liabilities: true),
            assetTotal: current.assets.map(NativeOverviewCapitalRead.money),
            liabilityTotal: current.liabilities.map(NativeOverviewCapitalRead.money),
            liabilityChange: NativeOverviewLiabilityProjection.change(read: read, query: query, current: current),
            netWorth: current.netWorth.map(NativeOverviewCapitalRead.money), monthly: history(read: read, query: query),
            monthChange: change.map(NativeOverviewCapitalRead.money),
            cashFlow: cash.map(NativeOverviewCapitalRead.money),
            valuationChange: valuation.map(NativeOverviewCapitalRead.money), gaps: Array(Set(gaps)).sorted(),
            isEstimated: current.isEstimated || selected.isEstimated || baseline.isEstimated
                || NativeOverviewQualification.usesConversion(report.rows, currency: query.reportingCurrency)
                || [change, cash, valuation].compactMap { $0 }.contains(where: NativeOverviewQualification.wasRounded))
    }

    private static func difference(_ first: ExactQuantity?, _ second: ExactQuantity?) throws -> ExactQuantity? {
        guard let first, let second else { return nil }
        return try first.subtracting(second)
    }

    private static func history(
        read: FinancialEngineRead, query: NativeOverviewQuery
    ) throws -> [NativeOverviewCapitalPoint] {
        let selected = query.period.end.year * 12 + query.period.end.month - 1
        var previous: ExactQuantity?
        var previousEstimated = false
        var result: [NativeOverviewCapitalPoint] = []
        for month in max(12, selected - 6)...selected {
            let next = month + 1
            let nextStart = try FinancialDate(year: next / 12, month: next % 12 + 1, day: 1)
            let end = try nextStart.adding(days: -1)
            let first = try FinancialDate(year: month / 12, month: month % 12 + 1, day: 1)
            if first > query.today {
                if month > selected - 6 {
                    result.append(
                        .init(date: end, assets: nil, liabilities: nil, netWorth: nil, change: nil, isEstimated: false))
                }
                previous = nil
                previousEstimated = false
                continue
            }
            let cutoff = min(end, query.today)
            let captured = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: cutoff)
            if month > selected - 6 {
                result.append(
                    try .init(
                        date: cutoff, assets: captured.assets.map(NativeOverviewCapitalRead.money),
                        liabilities: captured.liabilities.map(NativeOverviewCapitalRead.money),
                        netWorth: captured.netWorth.map(NativeOverviewCapitalRead.money),
                        change: difference(captured.netWorth, previous).map(NativeOverviewCapitalRead.money),
                        isEstimated: captured.isEstimated || previousEstimated))
            }
            previous = captured.netWorth
            previousEstimated = try captured.isEstimated
        }
        return result
    }
}
