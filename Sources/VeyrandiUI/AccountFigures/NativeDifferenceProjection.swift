#if os(iOS)
    import Foundation
    import VeyrandiCore

    extension DifferenceSummary {
        var rateSources: [String] {
            guard case let .loaded(totals) = phase else { return [] }
            return totals.missingRates?.currencyCodes ?? []
        }

        static func loading(month date: Date, hidden: Bool) -> Self {
            let calendar = Calendar(identifier: .gregorian)
            let month = calendar.dateInterval(of: .month, for: date) ?? .init(start: date, end: date + 1)
            return .init(
                period: .init(
                    start: month.start, end: month.end.addingTimeInterval(-1), calendar: calendar, timing: .inProgress),
                currency: .eur, isHidden: hidden, phase: .loading)
        }
    }

    enum NativeDifferenceProjection {
        static func summary(
            _ result: FinancialCalculationResult<FinancialReport>, hidden: Bool
        ) throws -> DifferenceSummary {
            guard let report = result.value,
                let start = NativeFinancialDay.display(report.query.period.start),
                let end = NativeFinancialDay.display(report.query.period.end)
            else { throw DomainValidationError.invalidState("report presentation") }
            let currency = result.context.reportingCurrency
            let missing = report.rows.filter { ($0.income || $0.expense || $0.refund) && $0.value == nil }
            let totals = try DifferenceTotals(
                difference: amount(report.totals.savings),
                income: report.rows.contains(where: \.income)
                    ? .init(
                        amount: amount(report.totals.income),
                        isEstimated: estimated(report.rows.filter(\.income), result))
                    : nil,
                expense: report.rows.contains(where: { $0.expense || $0.refund })
                    ? .init(
                        amount: amount(report.totals.netSpending),
                        isEstimated: estimated(report.rows.filter { $0.expense || $0.refund }, result)) : nil,
                missingRates: missingRates(missing))
            return .init(
                period: .init(
                    start: start, end: end, calendar: Calendar(identifier: .gregorian),
                    timing: report.query.period.end >= result.context.cutoff ? .inProgress : .past),
                currency: currency, isHidden: hidden, phase: .loaded(totals))
        }

        static func missingRates(_ missing: [FinancialReportRow]) -> DifferenceTotals.MissingRates? {
            guard !missing.isEmpty else { return nil }
            let absentIncome = missing.contains(where: \.income)
            let absentExpense = missing.contains { $0.expense || $0.refund }
            return .init(
                side: absentIncome && absentExpense ? .both : absentIncome ? .income : .expense,
                recordCount: Set(missing.map(\.event.id)).count,
                currencyCodes: Set(missing.map { $0.original.currency.code }).sorted())
        }

        private static func amount(_ quantity: ExactQuantity) throws -> Money {
            guard case .money(let currency) = quantity.unit else {
                throw DomainValidationError.invalidValue("report money unit")
            }
            return try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits)).money
        }

        private static func estimated(
            _ rows: [FinancialReportRow], _ result: FinancialCalculationResult<FinancialReport>
        ) throws -> Bool {
            for row in rows where row.original.currency != result.context.reportingCurrency {
                let selected = try ExchangeSelection.select(
                    pair: .init(source: row.original.currency, destination: result.context.reportingCurrency),
                    asOf: result.context.cutoff, rates: result.context.rates)
                if let selected, selected.observation.provenance.date < result.context.cutoff { return true }
            }
            return false
        }
    }

#endif
