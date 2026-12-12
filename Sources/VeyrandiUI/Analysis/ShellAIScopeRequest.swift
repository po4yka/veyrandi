import VeyrandiApplication
import VeyrandiCore

public struct ShellAIScopeRequest: Hashable, Sendable {
    let basis: CalculationReadBasis
    let cutoff: FinancialDate
    let units: Set<EntityID<AccountUnit>>
    let spending: NativeSpendingRequest
    let current: FinancialDateRange
    let previous: FinancialDateRange?

    func requiresNewReview(for source: CalculationReadBasis) throws -> Bool {
        guard source != basis else { return false }
        guard source.spaceID == basis.spaceID, source.storeID == basis.storeID,
            source.principal == basis.principal, source.accessRevision == basis.accessRevision
        else { throw NativeAnalysisFailure.accessChanged }
        guard spending.period.workComparison == nil, source.storeGeneration.rawValue > basis.storeGeneration.rawValue
        else { throw NativeAnalysisFailure.staleReview }
        return true
    }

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
        let eligible = NativeAnalysisAccountDisclosure.eligibleUnits(in: input.read, includingArchived: true)
        units = Set(eligible.filter { input.filter.account == nil || $0.account.id == input.filter.account }.map(\.id))
        spending = .init(
            period: .weeks(
                ending: current.end, includesImported: input.includesImported, category: input.filter.category),
            currency: input.reportingCurrency, rates: input.rates)
    }

    init(work: NativeWorkAnalysis, period: FinancialDateRange, basis: CalculationReadBasis, cutoff: FinancialDate) {
        self.basis = basis
        self.cutoff = cutoff
        current = period
        previous = nil
        units = []
        spending = .init(period: .work(period, work), currency: work.cost.currency)
    }

    init(year: FinancialDateRange, basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency) {
        self.basis = basis
        self.cutoff = cutoff
        current = year
        previous = nil
        units = []
        spending = .init(period: .subscriptionYear(year), currency: currency)
    }
}
