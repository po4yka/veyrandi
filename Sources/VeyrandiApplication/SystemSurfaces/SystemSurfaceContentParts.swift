import Foundation
import VeyrandiCore

struct SystemSurfaceContentParts {
    let read: FinancialEngineRead
    let query: NativeOverviewQuery
    let overview: NativeOverviewSnapshot

    var today: FinancialDate { query.today }
    var reporting: Currency { query.reportingCurrency }

    func cashFlow(firstWeekday: Int) throws -> SystemSurfaceCashFlow {
        guard let report = overview.report.value else { throw DomainValidationError.invalidState("cash flow") }
        let complete = report.flowTotalsComplete
        let incomeRows = report.rows.filter(\.income)
        let expenseRows = report.rows.filter { $0.expense || $0.refund }
        let income = try complete ? Self.amount(report.totals.income, estimated: converts(incomeRows)) : nil
        let expense = try complete ? Self.amount(report.totals.netSpending, estimated: converts(expenseRows)) : nil
        let difference =
            try complete
            ? Self.amount(
                report.totals.savings,
                estimated: income?.isEstimated == true || expense?.isEstimated == true)
            : nil
        let categories = try overview.categories.filter { !$0.isOther }.map { category in
            SystemSurfaceCashFlow.Category(
                category,
                amount: try category.complete ? Self.amount(category.amount, estimated: category.isEstimated) : nil)
        }
        return .init(
            period: query.period, difference: difference, income: income, expense: expense,
            weeks: try weeks(firstWeekday: firstWeekday), categories: categories)
    }

    private func weeks(firstWeekday: Int) throws -> [SystemSurfaceCashFlow.Week] {
        var result: [SystemSurfaceCashFlow.Week] = []
        var start = query.period.start
        while start <= query.period.end {
            let weekStart = try SystemSurfaceDisplay.weekStart(of: start, firstWeekday: firstWeekday)
            let dates = try FinancialDateRange(start: start, end: min(weekStart.adding(days: 6), query.period.end))
            let days = overview.days.filter { dates.contains($0.date) && $0.date <= today }
            var expense: SystemSurfaceAmount?
            if dates.start <= today, days.allSatisfy(\.complete), let first = days.first {
                let total = try days.dropFirst().reduce(first.netSpending) { try $0.adding($1.netSpending) }
                expense = try Self.amount(total, estimated: days.contains(where: \.expenseEstimated))
            }
            result.append(
                .init(
                    dates: dates, expense: expense, hasIncome: days.contains { $0.income.value.isPositive },
                    isCurrent: dates.contains(today)))
            start = try dates.end.adding(days: 1)
        }
        return result
    }

    func budgets() throws -> [SystemSurfaceBudget] {
        try read.ledger.planning.budgets.filter {
            $0.budget.metadata.state.isActive && $0.budget.definition.mode == .expenseLimit
        }.compactMap(budget)
    }

    private func budget(_ plan: BudgetPlan) throws -> SystemSurfaceBudget? {
        guard let period = NativeBudgetPace.currentPeriod(in: plan, today: today) else { return nil }
        let pace = try NativeBudgetPace.make(
            plan: plan, period: period, read: read, today: today, rates: query.rates)
        let ready = pace.state == .ready
        let estimated = pace.remaining?.isEstimated ?? false
        let envelopes = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: period, read: read, cutoff: today, rates: query.rates)
        let even = ready ? pace.even : nil
        let ahead: SystemSurfaceAmount? =
            if case .ahead(let amount) = even?.status { Self.amount(amount) } else { nil }
        return .init(
            budgetID: plan.budget.id.rawValue, name: plan.budget.definition.name, period: pace.period,
            daysLeft: SystemSurfaceDisplay.daysLeft(in: pace.period, on: today), limit: Self.amount(pace.limit),
            spent: Self.amount(pace.spent), remaining: Self.amount(pace.remaining),
            isOver: ready ? pace.isOver : nil, cumulative: ready ? pace.days.map(\.plotted) : [],
            envelopes: envelopes.map { envelope in
                .init(
                    id: envelope.ruleID.rawValue, name: envelope.name,
                    remaining: envelope.remaining.map { .init($0, isEstimated: estimated) },
                    isOver: envelope.remaining == nil ? nil : envelope.isOver)
            },
            evenPace: even?.line.map(\.value) ?? [], paceShare: even?.share, aheadBy: ahead)
    }

    func accounts() throws -> SystemSurfaceAccounts? {
        let book = read.ledger
        let positions = overview.capital.assets.map { ($0, false) } + overview.capital.liabilities.map { ($0, true) }
        let balances = try read.balances(asOf: today)
        let active = book.units.filter { $0.metadata.state.isActive }
        let rows = active.compactMap { unit -> SystemSurfaceAccounts.Row? in
            guard let match = positions.first(where: { $0.0.accountUnitID == unit.id }) else { return nil }
            let (position, liability) = match
            var original: SystemSurfaceAmount?
            if case .anchored(let money) = balances[.init(spaceID: book.spaceID, id: unit.id)] {
                original = .init(money)
            }
            let converted = position.amount.map {
                SystemSurfaceAmount(liability ? $0.negated() : $0, isEstimated: position.isEstimated)
            }
            return SystemSurfaceAccounts.Row(
                unitID: unit.id.rawValue,
                name: book.accounts.first { $0.id == unit.account.id }?.name ?? unit.currency.code,
                currency: unit.currency.code, original: original, converted: converted,
                isMissingRate: converted == nil && unit.currency != reporting)
        }
        guard !rows.isEmpty else { return nil }
        let values = rows.compactMap(\.converted)
        let total = try values.count == rows.count ? Self.sum(values, currency: reporting) : nil
        let used = Set(rows.filter { $0.converted != nil && $0.currency != reporting.code }.map(\.currency))
        let ratesDate = query.rates.filter { rate in
            rate.provenance.date <= today
                && (used.contains(rate.pair.source.code) || used.contains(rate.pair.destination.code))
        }.map(\.provenance.date).max()
        let missingRates = rows.filter(\.isMissingRate).count
        return .init(total: total, missingRates: missingRates, ratesDate: ratesDate, rows: rows)
    }

    func upcoming() throws -> SystemSurfaceUpcoming {
        let book = read.ledger
        let items = overview.upcoming.compactMap { item -> SystemSurfaceUpcoming.Item? in
            guard !item.isScheduledIncome else { return nil }
            var amount = item.amount
            var units: Set<EntityID<AccountUnit>> = []
            if let id = item.eventID {
                guard let event = book.events.first(where: { $0.id == id }) else { return nil }
                guard let spending = Self.spendingAmount(of: event) else { return nil }
                amount = spending.amount
                units = Set(event.movements.map(\.accountUnit.id))
            }
            let accountName = units.count == 1 ? units.first.flatMap(accountName(unit:)) : nil
            return SystemSurfaceUpcoming.Item(
                id: item.id, date: item.date, title: item.title,
                amount: amount.map { .init($0, isEstimated: item.isEstimated) },
                kind: item.kind == .subscription ? .subscription : .recorded, eventID: item.eventID?.rawValue,
                subscriptionID: item.subscriptionID?.rawValue, accountName: accountName, icon: icon(of: item)?.rawValue,
                service: service(of: item)?.id)
        }.sorted { ($0.date, $0.title, $0.id) < ($1.date, $1.title, $1.id) }
        let amounts = items.compactMap(\.amount)
        let complete =
            amounts.count == items.count && amounts.allSatisfy { $0.money.currency == reporting }
        return .init(
            horizonEnd: try today.adding(days: 13),
            total: try complete ? Self.sum(amounts, currency: reporting) : nil, items: items)
    }

    private func service(of item: NativeOverviewUpcoming) -> NativeServiceBrand? {
        if case .subscription(_, let service) = item.identity { return service }
        return nil
    }

    private func icon(of item: NativeOverviewUpcoming) -> CategoryIcon? {
        if case .category(_, let icon, _) = item.identity { return icon }
        let book = read.ledger
        return book.planning.subscriptions.first { $0.subscription.id == item.subscriptionID }
            .flatMap { NativeEntityIdentity.subscriptionCategory($0.subscription, in: book)?.icon }
    }

    private func accountName(unit: EntityID<AccountUnit>) -> String? {
        guard let account = read.ledger.units.first(where: { $0.id == unit })?.account.id else { return nil }
        return read.ledger.accounts.first { $0.id == account }?.name
    }

    func netWorth() throws -> SystemSurfaceNetWorth {
        let capital = overview.capital
        let history = NativeNetWorthHistory(points: capital.monthly, today: today)
        return .init(
            value: capital.netWorth.map { .init($0, isEstimated: capital.estimates.netWorth) },
            change: capital.monthChange.map { .init($0, isEstimated: capital.changeEstimated) },
            changeSince: try query.period.start.adding(days: -1), trend: history.rows.map(\.plotted))
    }

    func trips(_ trips: [NativeOverviewTrip]) throws -> [SystemSurfaceTrip] {
        let open = trips.filter { !$0.isClosed }.sorted {
            ($0.definition.dates.start, $0.id.uuidString) < ($1.definition.dates.start, $1.id.uuidString)
        }
        return try
            (open.filter { $0.definition.dates.contains(today) }
            + open.filter { $0.definition.dates.start > today }).map(trip)
    }

    private func trip(_ trip: NativeOverviewTrip) throws -> SystemSurfaceTrip {
        let projection = try NativeOverviewTripProjection.calculate(
            trip: trip, read: read, today: today, rates: query.rates)
        return .init(
            tripID: trip.id, name: trip.definition.name, dates: trip.definition.dates,
            currency: trip.definition.budget.currency.code, planned: .init(trip.definition.budget),
            spent: projection.spent.map {
                .init($0.money, isEstimated: projection.isEstimated || $0.quantization.wasRounded)
            })
    }

    func subscriptions() throws -> SystemSurfaceSubscriptions {
        let plans = read.ledger.planning.subscriptions
        let count = plans.filter { $0.subscription.metadata.state.isActive }.count
        let plan = try NativeSubscriptionPlan.make(plans: plans, today: today, reportingCurrency: reporting)
        var monthly: SystemSurfaceAmount?
        if plan.isComplete, plan.otherCurrency.isEmpty, plan.currency == reporting, let average = plan.averageMonth {
            monthly = try Self.amount(average, estimated: false)
        }
        return .init(activeCount: count, monthlyCost: monthly)
    }

    private func converts(_ rows: [FinancialReportRow]) -> Bool {
        ReportQualification.usesConversion(rows, currency: reporting)
    }

    static func amount(_ quantity: ExactQuantity, estimated: Bool) throws -> SystemSurfaceAmount {
        guard case .money(let currency) = quantity.unit else { throw DomainValidationError.currencyMismatch }
        let shown = try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits))
        return .init(shown.money, isEstimated: estimated || shown.quantization.wasRounded)
    }

    static func amount(_ figure: NativeBudgetFigure?) -> SystemSurfaceAmount? {
        figure.map { .init($0.money, isEstimated: $0.isEstimated) }
    }

    static func sum(_ amounts: [SystemSurfaceAmount], currency: Currency) throws -> SystemSurfaceAmount {
        let money = try amounts.reduce(Money(.zero, currency: currency)) { try $0.adding($1.money) }
        return .init(money, isEstimated: amounts.contains(where: \.isEstimated))
    }
}

extension SystemSurfaceContentParts {
    fileprivate struct Spending { let amount: Money? }

    fileprivate static func spendingAmount(of event: LedgerEvent) -> Spending? {
        var spending: [EventComponent] = []
        var incomplete = false
        for component in event.components {
            do {
                if try ReportFlow.kind(component: component, movements: event.movements).expense {
                    spending.append(component)
                }
            } catch {
                NativeFailureLog.record("system surface upcoming flow", error)
                incomplete = true
            }
        }
        guard let first = spending.first else { return nil }
        guard !incomplete, spending.allSatisfy({ $0.amount.currency == first.amount.currency }) else {
            return .init(amount: nil)
        }
        do {
            return .init(amount: try spending.dropFirst().reduce(first.amount) { try $0.adding($1.amount) })
        } catch {
            NativeFailureLog.record("system surface upcoming amount", error)
            return .init(amount: nil)
        }
    }
}
