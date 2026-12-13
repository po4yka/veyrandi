import Foundation

public enum FinancialReportEngine {
    public static func calculate(
        _ read: FinancialReportRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<FinancialReport> {
        try read.source.context.requireCurrent(currentReadBasis)
        let index = try ReportSelectionValidation.validate(read)
        let ordered = read.query.candidates(in: read.source.ledger).sorted {
            precedes($0, $1, basis: read.query.dateBasis)
        }
        let context = try ReportAssociationValidation.capturedContext(read)
        return try calculate(read, index: index, ordered: ordered, context: context)
    }

    private struct Month: Hashable {
        let year: Int
        let month: Int

        init(_ day: FinancialDate) {
            year = day.year
            month = day.month
        }
    }

    public struct MonthlyReports: Sendable {
        private let source: FinancialLedgerRead
        private let index: ReportIndex
        private let events: [Month: [LedgerEvent]]

        public init(source: FinancialLedgerRead) throws {
            self.source = source
            let cutoff = source.context.cutoff
            let query = try FinancialReportQuery(period: .init(start: cutoff, end: cutoff))
            index = try ReportSelectionValidation.validate(.init(source: source, query: query))
            var months: [Month: [LedgerEvent]] = [:]
            for event in source.ledger.events {
                try Task.checkCancellation()
                let date = event.dates.financialDate
                if event.metadata.state.hasFinancialEffect && date <= cutoff {
                    months[Month(date), default: []].append(event)
                }
            }
            events = months
        }

        public func report(in period: FinancialDateRange) throws -> FinancialCalculationResult<FinancialReport>? {
            let month = Month(period.start)
            guard month == Month(period.end) else { throw DomainValidationError.invalidValue("report month") }
            guard let matching = events[month] else { return nil }
            let read = FinancialReportRead(source: source, query: .init(period: period))
            let ordered = matching.sorted { precedes($0, $1, basis: .financial) }
            return try calculate(read, index: index, ordered: ordered, context: source.context)
        }
    }

    private static func calculate(
        _ read: FinancialReportRead, index: ReportIndex, ordered: [LedgerEvent], context: FinancialCalculationContext
    ) throws -> FinancialCalculationResult<FinancialReport> {
        var state = FinancialReportState(read: read, index: index)
        if read.query.period.end > read.source.context.cutoff { state.gaps.append("report-future-period") }
        for event in ordered where event.metadata.state.hasFinancialEffect {
            try Task.checkCancellation()
            try state.include(event)
        }
        let report = try FinancialReport(
            read: read, rows: state.rows, totals: state.totals(),
            flowTotalsComplete: state.flowTotalsComplete, holdsImported: state.holdsImported)
        return try .init(
            context: context, formula: "ledger-report", value: report,
            gaps: state.gaps)
    }

    private static func precedes(_ first: LedgerEvent, _ second: LedgerEvent, basis: LedgerDateBasis) -> Bool {
        let firstDate = first.dates.day(for: basis) ?? first.dates.financialDate
        let secondDate = second.dates.day(for: basis) ?? second.dates.financialDate
        if firstDate != secondDate { return firstDate < secondDate }
        if first.dates.financialDate != second.dates.financialDate {
            return first.dates.financialDate < second.dates.financialDate
        }
        if first.dates.recordedAt != second.dates.recordedAt { return first.dates.recordedAt < second.dates.recordedAt }
        return first.id.rawValue < second.id.rawValue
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
            context: current.context.capturingLedger(previous.context.inputs),
            formula: "period-comparison", value: value,
            gaps: previous.gaps.map { "previous:" + $0 } + current.gaps.map { "current:" + $0 })
    }
}

struct FinancialReportState {
    let read: FinancialReportRead
    let index: ReportIndex
    var rows: [FinancialReportRow] = []
    var gaps: [String] = []
    var flowTotalsComplete = true
    var holdsImported = false

    private var scope: ReportScope { .init(read: read, index: index) }

    mutating func include(_ event: LedgerEvent) throws {
        guard !event.content.annotations.excludedFromReports else { return }
        let imported = event.origin?.imported != nil
        guard read.query.selection.includesImported || !imported else { return }
        guard event.dates.financialDate <= read.source.context.cutoff else { return }
        guard let date = event.dates.day(for: read.query.dateBasis) else { return try includeUndated(event) }
        guard read.query.period.contains(date), date <= read.source.context.cutoff else { return }
        for component in event.components {
            let pieces = try ReportRowSelection.rows(event: event, component: component, date: date, scope: scope)
            recordGaps(of: pieces)
            rows += pieces
            if imported, !pieces.isEmpty { holdsImported = true }
        }
    }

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
