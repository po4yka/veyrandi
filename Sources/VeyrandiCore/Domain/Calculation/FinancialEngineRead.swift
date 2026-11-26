public struct FinancialEngineRead: Hashable, Sendable {
    public let ledger: LedgerBook
    public let basis: CalculationReadBasis

    public init(ledger: LedgerBook, basis: CalculationReadBasis) throws {
        guard ledger.spaceID == basis.spaceID else { throw DomainValidationError.scopeMismatch }
        guard ledger.generation == basis.storeGeneration else { throw DomainValidationError.conflict }
        self.ledger = ledger
        self.basis = basis
    }

    public func balances(asOf cutoff: FinancialDate) throws -> [ScopedReference<AccountUnit>: BalanceBasis] {
        let balances = try ledger.balances(asOf: cutoff)
        return Dictionary(uniqueKeysWithValues: balances.map { ($0.unit, $0.basis) })
    }

    public func fundingRead(
        cutoff: FinancialDate, reportingCurrency: Currency, records: FundingRecords = FundingRecords()
    ) throws -> FundingRead {
        var captured = records
        captured.accounts = ledger.accounts
        captured.units = ledger.units
        captured.events = ledger.events
        captured.balances = try balances(asOf: cutoff)
        return try FundingRead(basis: basis, cutoff: cutoff, reportingCurrency: reportingCurrency, records: captured)
    }

    public func forecastRead(
        cutoff: FinancialDate, horizon: FinancialDateRange, reportingCurrency: Currency,
        records: ForecastRecords = ForecastRecords(), balanceFloor: Money? = nil
    ) throws -> ForecastRead {
        var captured = records
        captured.accounts = ledger.accounts
        captured.units = ledger.units
        captured.events = ledger.events
        captured.startingBalances = try balances(asOf: cutoff)
        captured.futureOpenings = Dictionary(
            uniqueKeysWithValues: ledger.openings.filter { $0.metadata.state.hasFinancialEffect && $0.date > cutoff }
                .map { ($0.accountUnit, $0) })
        return try ForecastRead(
            basis: basis, cutoff: cutoff, horizon: horizon, reportingCurrency: reportingCurrency,
            records: captured, balanceFloor: balanceFloor)
    }
}
