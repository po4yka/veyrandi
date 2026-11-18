import Foundation
import VeyrandiCore

/// The sections of the snapshot content, from one Overview calculation of the current month.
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

    /// Weeks of the month that start on `firstWeekday` and are clipped to the month.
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
                expense = try Self.amount(total, estimated: days.contains(where: \.isEstimated))
            }
            result.append(
                .init(
                    dates: dates, expense: expense, hasIncome: days.contains { $0.income.value.isPositive },
                    isCurrent: dates.contains(today)))
            start = try dates.end.adding(days: 1)
        }
        return result
    }

    /// The active expense-limit budgets in plan order.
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
        let rows = try book.units.filter { $0.metadata.state.isActive }.map { unit in
            let balance = try book.balance(for: .init(spaceID: book.spaceID, id: unit.id), asOf: today)
            var original: SystemSurfaceAmount?
            if case .anchored(let money) = balance.basis { original = .init(money) }
            let match = positions.first { $0.0.accountUnitID == unit.id }
            let converted = try match.flatMap { position, liability in
                try position.amount.map {
                    SystemSurfaceAmount(try liability ? $0.negated() : $0, isEstimated: position.isEstimated)
                }
            }
            return SystemSurfaceAccounts.Row(
                unitID: unit.id.rawValue,
                name: book.accounts.first { $0.id == unit.account.id }?.name ?? unit.currency.code,
                currency: unit.currency.code, original: original, converted: converted,
                // A reporting-currency row without a value has an unknown balance, not a missing rate.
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
            var amount = item.amount
            var units: Set<EntityID<AccountUnit>> = []
            if let id = item.eventID {
                // Upcoming lists payments: a future record counts only with a spending part, as the reports classify
                // it, so income, refunds, and transfers between own accounts are not listed. Its amount is that part.
                guard let event = book.events.first(where: { $0.id == id }) else { return nil }
                let spending = event.components.filter {
                    (try? ReportFlow.kind(component: $0, movements: event.movements))?.expense == true
                }
                guard let first = spending.first else { return nil }
                amount =
                    spending.allSatisfy { $0.amount.currency == first.amount.currency }
                    ? try? spending.dropFirst().reduce(first.amount) { try $0.adding($1.amount) } : nil
                units = Set(event.movements.map(\.accountUnit.id))
            }
            let accountName = units.count == 1 ? units.first.flatMap(accountName(unit:)) : nil
            return SystemSurfaceUpcoming.Item(
                id: item.id, date: item.date, title: item.title,
                amount: amount.map { .init($0, isEstimated: item.isEstimated) },
                kind: item.kind == .subscription ? .subscription : .recorded, eventID: item.eventID?.rawValue,
                subscriptionID: item.subscriptionID?.rawValue, accountName: accountName)
        }.sorted { ($0.date, $0.title, $0.id) < ($1.date, $1.title, $1.id) }
        let amounts = items.compactMap(\.amount)
        let complete =
            amounts.count == items.count && amounts.allSatisfy { $0.money.currency == reporting }
        return .init(
            horizonEnd: try today.adding(days: 13),
            total: try complete ? Self.sum(amounts, currency: reporting) : nil, items: items)
    }

    private func accountName(unit: EntityID<AccountUnit>) -> String? {
        guard let account = read.ledger.units.first(where: { $0.id == unit })?.account.id else { return nil }
        return read.ledger.accounts.first { $0.id == account }?.name
    }

    func netWorth() throws -> SystemSurfaceNetWorth {
        let capital = overview.capital
        let history = NativeNetWorthHistory(points: capital.monthly, today: today)
        return .init(
            value: capital.netWorth.map { .init($0, isEstimated: capital.isEstimated) },
            change: capital.monthChange.map { .init($0, isEstimated: capital.isEstimated) },
            changeSince: try query.period.start.adding(days: -1), trend: history.rows.compactMap(\.plotted))
    }

    /// The open trips in progress today, then the open trips ahead, each by start date.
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

    /// The monthly cost is the average month of the 12-month subscription plan. It is nil when the plan has a gap
    /// or a subscription in another currency, because the average is then not complete.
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
        NativeOverviewQualification.usesConversion(rows, currency: reporting)
    }

    /// The quantity at the minor units of its currency. Rounding makes the amount an estimate.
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
