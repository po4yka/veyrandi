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
        let stableCapital =
            selected.quantities == baseline.quantities && selected.debts == baseline.debts
            && selected.noncash == baseline.noncash
        let attributionComplete =
            try stableCapital && cash != nil
            && cashBridgeIsComplete(read: read, query: query, report: report, selected: selected, baseline: baseline)
        let valuation = try attributionComplete ? difference(change, cash) : nil
        var gaps = current.gaps
        if change == nil { gaps.append("overview month opening basis unavailable") }
        if !attributionComplete { gaps.append("overview valuation attribution unavailable") }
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

    /// A report exclusion changes presentation only. Every economic cash movement still needs a bridge.
    private static func cashBridgeIsComplete(
        read: FinancialEngineRead, query: NativeOverviewQuery, report: FinancialReport,
        selected: NativeOverviewCapitalRead, baseline: NativeOverviewCapitalRead
    ) throws -> Bool {
        let units = accountUnits(selected)
        guard units == accountUnits(baseline), selected.netWorth != nil, baseline.netWorth != nil else { return false }
        let context = report.read.source.context
        var actual = ExactQuantity(value: .zero, unit: .money(query.reportingCurrency))
        for event in read.ledger.events where event.metadata.state.hasFinancialEffect {
            try Task.checkCancellation()
            guard query.period.contains(event.dates.financialDate), event.dates.financialDate <= query.today else {
                continue
            }
            for movement in event.movements where units.contains(movement.accountUnit.id) {
                guard let amount = try context.converted(movement.amount) else { return false }
                actual = try actual.adding(amount)
            }
        }
        return actual == report.totals.savings
    }

    private static func accountUnits(_ source: NativeOverviewCapitalRead) -> Set<EntityID<AccountUnit>> {
        Set(
            source.rows.compactMap { row in
                if case .account(let unit) = row.route { return unit }
                return nil
            })
    }

    private static func difference(_ first: ExactQuantity?, _ second: ExactQuantity?) throws -> ExactQuantity? {
        guard let first, let second else { return nil }
        return try first.subtracting(second)
    }

    private static func history(
        read: FinancialEngineRead, query: NativeOverviewQuery
    ) throws -> [NativeOverviewCapitalPoint] {
        let selected = query.period.end.year * 12 + query.period.end.month - 1
        // The points are the six months before the selected month and the selected month, which ends today when
        // it is the current month. The month before the first point is read as the basis of its change only.
        let firstShown = selected - 6
        var previous: ExactQuantity?
        var previousEstimated = false
        var result: [NativeOverviewCapitalPoint] = []
        for month in max(12, firstShown - 1)...selected {
            let next = month + 1
            let nextStart = try FinancialDate(year: next / 12, month: next % 12 + 1, day: 1)
            let end = try nextStart.adding(days: -1)
            let first = try FinancialDate(year: month / 12, month: month % 12 + 1, day: 1)
            if first > query.today {
                if month >= firstShown {
                    result.append(
                        .init(date: end, assets: nil, liabilities: nil, netWorth: nil, change: nil, isEstimated: false))
                }
                previous = nil
                previousEstimated = false
                continue
            }
            let cutoff = min(end, query.today)
            let captured = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: cutoff)
            if month >= firstShown {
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
