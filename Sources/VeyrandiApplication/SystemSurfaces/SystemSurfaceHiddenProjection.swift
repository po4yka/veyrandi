extension SystemSurfaceSnapshot {
    public var widgetSpaces: [SystemSurfaceContent] {
        guard amountsHidden else { return spaces }
        return spaces.enumerated().map { index, space in
            space.hidingAmounts(maskingNamesInSpace: index)
        }
    }
}

extension SystemSurfaceContent {
    func hidingAmounts(maskingNamesInSpace space: Int? = nil) -> SystemSurfaceContent {
        func name(_ saved: String, _ index: Int) -> String {
            space == nil ? saved : "••• \(index + 1)"
        }
        return .init(
            spaceID: spaceID, spaceName: name(spaceName, space ?? 0), reportingCurrency: reportingCurrency,
            cashFlow: cashFlow?.hidingAmounts(), previousCashFlow: previousCashFlow?.hidingAmounts(),
            budgets: budgets.enumerated().map { index, budget in
                .init(
                    budgetID: budget.budgetID, name: name(budget.name, index), period: budget.period,
                    daysLeft: budget.daysLeft, limit: nil, spent: nil, remaining: nil, isOver: nil, cumulative: [],
                    envelopes: budget.envelopes.enumerated().map { offset, envelope in
                        .init(id: envelope.id, name: name(envelope.name, offset), remaining: nil, isOver: nil)
                    })
            },
            accounts: accounts.map { accounts in
                .init(
                    total: nil, missingRates: accounts.missingRates, ratesDate: accounts.ratesDate,
                    rows: accounts.rows.enumerated().map { index, row in
                        .init(
                            unitID: row.unitID, name: name(row.name, index), currency: row.currency,
                            original: nil, converted: nil, isMissingRate: row.isMissingRate)
                    })
            },
            upcoming: .init(
                horizonEnd: upcoming.horizonEnd, total: nil,
                items: upcoming.items.enumerated().map { index, item in
                    .init(
                        id: item.id, date: item.date, title: name(item.title, index), amount: nil, kind: item.kind,
                        eventID: item.eventID, subscriptionID: item.subscriptionID,
                        accountName: space == nil ? item.accountName : nil, icon: space == nil ? item.icon : nil,
                        service: space == nil ? item.service : nil)
                }),
            netWorth: netWorth.map { .init(value: nil, change: nil, changeSince: $0.changeSince, trend: []) },
            trips: trips.enumerated().map { index, trip in
                .init(
                    tripID: trip.tripID, name: name(trip.name, index), dates: trip.dates, currency: trip.currency,
                    planned: nil, spent: nil)
            },
            subscriptions: .init(activeCount: subscriptions.activeCount, monthlyCost: nil))
    }
}

extension SystemSurfaceCashFlow {
    fileprivate func hidingAmounts() -> SystemSurfaceCashFlow {
        .init(
            period: period, difference: nil, income: nil, expense: nil,
            weeks: weeks.map { .init(dates: $0.dates, expense: nil, hasIncome: false, isCurrent: $0.isCurrent) },
            categories: [])
    }
}
