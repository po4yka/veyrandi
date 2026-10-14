#if os(iOS)
    import Foundation
    import VeyrandiCore

    /// Presentation quantization follows the Core currency policy after exact totals have been calculated.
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
            let absentIncome = missing.contains(where: \.income)
            let absentExpense = missing.contains { $0.expense || $0.refund }
            let rates: DifferenceTotals.MissingRates? =
                missing.isEmpty
                ? nil
                : .init(
                    side: absentIncome && absentExpense ? .both : absentIncome ? .income : .expense,
                    recordCount: Set(missing.map(\.event.id)).count,
                    currencyCodes: Set(missing.map { $0.original.currency.code }).sorted())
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
                missingRates: rates)
            return .init(
                period: .init(
                    start: start, end: end, calendar: Calendar(identifier: .gregorian),
                    timing: report.query.period.end >= result.context.cutoff ? .inProgress : .past),
                currency: currency, isHidden: hidden, phase: .loaded(totals))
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
