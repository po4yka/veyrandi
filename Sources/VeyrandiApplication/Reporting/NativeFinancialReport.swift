public import VeyrandiCore

/// A report retains one accepted ledger basis and explicit reporting inputs.
public enum NativeFinancialReport {
    public static func calculate(
        read: FinancialEngineRead, query: FinancialReportQuery, cutoff: FinancialDate,
        reportingCurrency: Currency, rates: [ExchangeRateBasis] = []
    ) throws -> FinancialCalculationResult<FinancialReport> {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: reportingCurrency, rates: rates)
        return try FinancialReportEngine.calculate(
            .init(source: .init(context: context, ledger: read.ledger), query: query),
            currentReadBasis: read.basis)
    }
}
