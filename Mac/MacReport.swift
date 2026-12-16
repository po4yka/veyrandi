import Foundation
import VeyrandiApplication
import VeyrandiCore

struct MacReport: Sendable {
    struct Request: Hashable, Sendable {
        let basis: CalculationReadBasis
        let month: NativeStoryMonth
        let today: FinancialDate
        let weekday: Int
        let currency: Currency
        let preferences: NativeCurrencyPreferences
        let zone: TimeZone
    }

    struct Balance: Identifiable, Sendable {
        let unit: AccountUnit
        let account: Account
        let amount: Money?
        var id: EntityID<AccountUnit> { unit.id }
        var name: String { account.name }
        var code: String { unit.currency.code }
    }

    let request: Request
    let snapshot: NativeOverviewSnapshot
    let balances: [Balance]
    let categories: [NativeOverviewCategory]
    let plans: [MacPlanRow]
    let nextPayment: NativeDebtPaymentStep?
    let upcomingPeriod: FinancialDateRange

    var future: Bool { snapshot.query.period.start > request.today }
    var sparse: Bool {
        snapshot.days.lazy.filter { $0.complete && $0.canSelect && !$0.netSpending.value.isZero }.prefix(2).count < 2
    }

    @concurrent static func load(
        _ request: Request, read: FinancialEngineRead, now: Date
    ) async throws -> MacReport {
        guard read.basis == request.basis else { throw DomainValidationError.conflict }
        let query = try NativeOverviewQuery(
            period: request.month.period, today: request.today, firstWeekday: request.weekday,
            reportingCurrency: request.currency, rates: request.preferences.activeRates,
            valuationInstant: now, timeZone: request.zone)
        let snapshot = try NativeOverviewProjection.calculate(read: read, query: query)
        let book = read.ledger
        let accounts = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0) })
        let balances = try book.units.compactMap { unit -> Balance? in
            try Task.checkCancellation()
            guard unit.metadata.state.isActive, let account = accounts[unit.account.id],
                account.metadata.state.isActive
            else { return nil }
            let balance = try book.balance(for: .init(spaceID: book.spaceID, id: unit.id), asOf: request.today)
            let amount: Money?
            if case .anchored(let value) = balance.basis { amount = value } else { amount = nil }
            return Balance(unit: unit, account: account, amount: amount)
        }
        let nextPayment: NativeDebtPaymentStep?
        do {
            nextPayment = try NativeDebtPaymentTimeline.next(of: book.capital.debts, read: read, cutoff: request.today)
        } catch {
            nextPayment = nil
        }
        return try MacReport(
            request: request, snapshot: snapshot, balances: balances,
            categories: NativeOverviewProjection.chartCategories(snapshot.categories),
            plans: MacPlanRow.rows(snapshot: snapshot, read: read), nextPayment: nextPayment,
            upcomingPeriod: FinancialDateRange(start: query.today, end: query.today.adding(days: 13)))
    }

    var income: Money? { flow(snapshot.report.value?.totals.income) }
    var spending: Money? { flow(snapshot.report.value?.totals.netSpending) }
    var difference: Money? { flow(snapshot.report.value?.totals.savings) }

    private func flow(_ quantity: ExactQuantity?) -> Money? {
        guard snapshot.report.value?.flowTotalsComplete == true else { return nil }
        return quantity?.quantizedMoney?.money
    }

    var incomeEstimated: Bool {
        snapshot.incomeUsesConversion
            || snapshot.report.value?.totals.income.quantizedMoney?.quantization.wasRounded == true
    }

    var spendingEstimated: Bool {
        snapshot.expenseUsesConversion
            || snapshot.report.value?.totals.netSpending.quantizedMoney?.quantization.wasRounded == true
    }
}
