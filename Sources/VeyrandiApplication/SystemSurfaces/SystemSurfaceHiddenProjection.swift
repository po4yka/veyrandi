extension SystemSurfaceContent {
    /// The content for hidden mode: no amount and no financial mark. Names, dates, and counts stay.
    func hidingAmounts() -> SystemSurfaceContent {
        .init(
            spaceID: spaceID, spaceName: spaceName, reportingCurrency: reportingCurrency,
            cashFlow: cashFlow.map { flow in
                .init(
                    period: flow.period, difference: nil, income: nil, expense: nil,
                    weeks: flow.weeks.map {
                        .init(dates: $0.dates, expense: nil, hasIncome: false, isCurrent: $0.isCurrent)
                    },
                    categories: flow.categories.map { .init(categoryID: $0.categoryID, name: $0.name, amount: nil) })
            },
            budget: budget.map {
                .init(
                    budgetID: $0.budgetID, name: $0.name, period: $0.period, daysLeft: $0.daysLeft, limit: nil,
                    spent: nil, remaining: nil, isOver: nil, cumulative: [])
            },
            accounts: accounts.map { accounts in
                .init(
                    total: nil, missingRates: accounts.missingRates, ratesDate: accounts.ratesDate,
                    rows: accounts.rows.map {
                        .init(unitID: $0.unitID, name: $0.name, currency: $0.currency, original: nil, converted: nil)
                    })
            },
            upcoming: .init(
                horizonEnd: upcoming.horizonEnd, total: nil,
                items: upcoming.items.map {
                    .init(
                        id: $0.id, date: $0.date, title: $0.title, amount: nil, kind: $0.kind, eventID: $0.eventID,
                        subscriptionID: $0.subscriptionID, accountName: $0.accountName)
                }),
            netWorth: netWorth.map { .init(value: nil, change: nil, changeSince: $0.changeSince, trend: []) },
            trip: trip.map {
                .init(
                    tripID: $0.tripID, name: $0.name, dates: $0.dates, currency: $0.currency, planned: nil,
                    spent: nil)
            },
            subscriptions: .init(activeCount: subscriptions.activeCount, monthlyCost: nil))
    }
}
