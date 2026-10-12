import Foundation

public enum FinancialReportEngine {
    public static func calculate(
        _ read: FinancialReportRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<FinancialReport> {
        try read.source.context.requireCurrent(currentReadBasis)
        let index = try ReportSelectionValidation.validate(read)
        var state = FinancialReportState(read: read, index: index)
        if read.query.period.end > read.source.context.cutoff { state.gaps.append("report-future-period") }
        let ordered = read.source.ledger.events.sorted { precedes($0, $1, basis: read.query.dateBasis) }
        for event in ordered where event.metadata.state.hasFinancialEffect {
            try Task.checkCancellation()
            try state.include(event)
        }
        let report = try FinancialReport(
            read: read, rows: state.rows, totals: state.totals(),
            flowTotalsComplete: state.flowTotalsComplete)
        return try .init(
            context: ReportAssociationValidation.capturedContext(read), formula: "ledger-report", value: report,
            gaps: state.gaps)
    }

    /// Report order: selected date, financial date, recording instant, then event id.
    /// An undated event sorts by its financial date.
    private static func precedes(_ first: LedgerEvent, _ second: LedgerEvent, basis: LedgerDateBasis) -> Bool {
        let firstDate = first.dates.day(for: basis) ?? first.dates.financialDate
        let secondDate = second.dates.day(for: basis) ?? second.dates.financialDate
        if firstDate != secondDate { return firstDate < secondDate }
        if first.dates.financialDate != second.dates.financialDate {
            return first.dates.financialDate < second.dates.financialDate
        }
        if first.dates.recordedAt != second.dates.recordedAt { return first.dates.recordedAt < second.dates.recordedAt }
        return first.id.rawValue.uuidString < second.id.rawValue.uuidString
    }

    public static func compare(
        previous: FinancialCalculationResult<FinancialReport>,
        current: FinancialCalculationResult<FinancialReport>,
        currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<FinancialPeriodComparison> {
        try previous.requireCurrent(currentReadBasis)
        try current.requireCurrent(currentReadBasis)
        guard let old = previous.value, let next = current.value,
            old.query.selection == next.query.selection, old.query.dateBasis == next.query.dateBasis,
            previous.context.reportingCurrency == current.context.reportingCurrency,
            old.query.period.end < next.query.period.start
        else { throw DomainValidationError.invalidValue("unaligned reports") }
        let change = try next.totals.netSpending.subtracting(old.totals.netSpending)
        let complete =
            old.flowTotalsComplete && next.flowTotalsComplete
            && !previous.gaps.contains("report-future-period") && !current.gaps.contains("report-future-period")
        let relative =
            try complete && old.totals.netSpending.value.isPositive
            ? change.value.divided(by: old.totals.netSpending.value) : nil
        let value = FinancialPeriodComparison(
            previousContext: previous.context, currentContext: current.context,
            previous: old, current: next, change: change,
            relativeChange: relative,
            sameDuration: old.query.period.start.days(to: old.query.period.end)
                == next.query.period.start.days(to: next.query.period.end))
        return try .init(
            context: current.context.capturing(previous.context.inputs),
            formula: "period-comparison", value: value,
            gaps: previous.gaps.map { "previous:" + $0 } + current.gaps.map { "current:" + $0 })
    }
}

struct FinancialReportState {
    let read: FinancialReportRead
    let index: ReportIndex
    var rows: [FinancialReportRow] = []
    var gaps: [String] = []
    /// False when a row that counts as income, expense or refund has no value, or has no date.
    var flowTotalsComplete = true

    private var scope: ReportScope { .init(read: read, index: index) }

    mutating func include(_ event: LedgerEvent) throws {
        guard !event.content.annotations.excludedFromReports else { return }
        guard event.dates.financialDate <= read.source.context.cutoff else { return }
        guard let date = event.dates.day(for: read.query.dateBasis) else { return try includeUndated(event) }
        guard read.query.period.contains(date), date <= read.source.context.cutoff else { return }
        for component in event.components {
            let pieces = try ReportRowSelection.rows(event: event, component: component, date: date, scope: scope)
            recordGaps(of: pieces)
            rows += pieces
        }
    }

    /// An event without the selected date adds no rows. It adds a gap when the query would have selected it.
    private mutating func includeUndated(_ event: LedgerEvent) throws {
        var undated: [FinancialReportRow] = []
        for component in event.components {
            undated += try ReportRowSelection.rows(
                event: event, component: component, date: event.dates.financialDate, scope: scope)
        }
        if !undated.isEmpty { gaps.append("report-date:\(event.id.rawValue)") }
        if undated.contains(where: \.countsInFlowTotals) { flowTotalsComplete = false }
    }

    private mutating func recordGaps(of pieces: [FinancialReportRow]) {
        for row in pieces {
            if row.value == nil {
                gaps.append("report-rate:\(row.original.currency.code)")
                if row.countsInFlowTotals { flowTotalsComplete = false }
            }
            if row.cashInflow == nil || row.cashOutflow == nil {
                gaps.append("report-cash-rate:\(row.component.id.rawValue)")
            }
        }
    }

    func totals() throws -> FinancialReportTotals {
        let zero = ExactQuantity(value: .zero, unit: .money(read.source.context.reportingCurrency))
        var income = zero
        var expenses = zero
        var refunds = zero
        var cashInflow = zero
        var cashOutflow = zero
        for row in rows {
            if let value = row.cashInflow { cashInflow = try cashInflow.adding(value) }
            if let value = row.cashOutflow { cashOutflow = try cashOutflow.adding(value) }
            guard let amount = row.value else { continue }
            if row.income { income = try income.adding(amount) }
            if row.expense { expenses = try expenses.adding(amount) }
            if row.refund { refunds = try refunds.adding(amount) }
        }
        let net = try expenses.subtracting(refunds)
        let savings = try income.subtracting(net)
        let period = read.query.period
        let lastElapsed = min(period.end, read.source.context.cutoff)
        let average: ExactQuantity? =
            lastElapsed < period.start
            ? nil
            : try net.scaled(
                by: ExactRational.one.divided(
                    by: ExactRational(ExactDecimal(integer: Int64(period.start.days(to: lastElapsed) + 1)))))
        return try FinancialReportTotals(
            income: income, expenses: expenses, refunds: refunds, netSpending: net,
            savings: savings,
            savingsRate: flowTotalsComplete && income.value.isPositive
                ? savings.value.divided(by: income.value) : nil,
            averageDailySpending: average,
            cashInflow: cashInflow, cashOutflow: cashOutflow, netCashFlow: cashInflow.subtracting(cashOutflow))
    }
}
