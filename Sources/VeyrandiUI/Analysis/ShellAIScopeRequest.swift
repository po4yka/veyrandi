import VeyrandiApplication
import VeyrandiCore

public struct ShellAIScopeRequest: Hashable, Sendable {
    let basis: CalculationReadBasis
    let cutoff: FinancialDate
    let units: Set<EntityID<AccountUnit>>
    let spending: NativeSpendingRequest
    let current: FinancialDateRange
    let previous: FinancialDateRange?

    init?(restoring prepared: NativeAnalysisPrepared) {
        guard prepared.request.spending.period.isCard else { return nil }
        basis = prepared.source
        cutoff = prepared.request.cutoff
        current = prepared.spending.window.current
        previous = prepared.spending.window.previous
        units = prepared.request.selectedUnits
        spending = prepared.request.spending
    }

    init(weeks: NativeAnalyticsWeekComparison, input: NativeAnalyticsInput) {
        basis = input.read.basis
        cutoff = input.today
        current = weeks.second
        previous = weeks.first
        units = Self.activeUnits(in: input.read, account: input.filter.account)
        spending = .init(
            period: .weeks(
                ending: current.end, includesImported: input.includesImported, category: input.filter.category),
            currency: input.reportingCurrency, rates: input.rates)
    }

    init(
        work: NativeOverviewWorkInsight, read: FinancialEngineRead, cutoff: FinancialDate,
        currency: Currency, rates: [ExchangeRateBasis]
    ) {
        basis = read.basis
        self.cutoff = cutoff
        current = work.period
        previous = nil
        let active = Self.activeUnits(in: read)
        if case .record(let id) = work.cost {
            let event = read.ledger.events.first { $0.id == id && $0.metadata.state.isActive }
            units = active.intersection(event?.movements.map(\.accountUnit.id) ?? [])
        } else {
            units = active
        }
        spending = .init(period: .work(work.period), currency: currency, rates: rates)
    }

    init(year: FinancialDateRange, basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency) {
        self.basis = basis
        self.cutoff = cutoff
        current = year
        previous = nil
        units = []
        spending = .init(period: .subscriptionYear(year), currency: currency)
    }

    private static func activeUnits(in read: FinancialEngineRead, account: EntityID<Account>? = nil)
        -> Set<EntityID<AccountUnit>>
    {
        let accounts = Set(read.ledger.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        return Set(
            read.ledger.units.filter {
                $0.metadata.state.isActive && accounts.contains($0.account.id)
                    && (account == nil || $0.account.id == account)
            }.map(\.id))
    }
}
