import VeyrandiCore

extension NativeOverviewSampleLedger {
    func subscription(_ index: Int) throws -> SubscriptionPlan {
        let names = ["Music streaming", "Cloud storage", "Domain renewal"]
        let amounts = ["9.99", "2.99", "23.91"]
        let first = try [date(9, 28), date(10, 3), date(10, 7)][index]
        let schedules: [RecurrenceSchedule] = [
            .monthly(every: 1, day: 28), .monthly(every: 1, day: 3), .yearly(every: 1, month: first.month, day: 7),
        ]
        let horizon = try FinancialDateRange(start: dataset.referenceDate, end: dataset.referenceDate.adding(days: 365))
        let terms = try RecurrenceTerms(
            id: .init(id(301 + index * 10)), metadata: metadata, effective: .init(start: first, end: horizon.end),
            settings: .init(schedule: schedules[index], clock: .init(timeZoneIdentifier: "UTC")))
        let rule = try RecurrenceRule(
            id: .init(id(302 + index * 10)), metadata: metadata, name: dataset.name(names[index]),
            terms: [.init(spaceID: dataset.scope.spaceID, id: terms.id)])
        let subscription = try Subscription(
            id: .init(id(303 + index * 10)), metadata: metadata, name: dataset.name(names[index]),
            recurrence: .init(spaceID: dataset.scope.spaceID, id: rule.id))
        let price = try SubscriptionTerms(
            id: .init(id(304 + index * 10)), metadata: metadata,
            subscription: .init(spaceID: dataset.scope.spaceID, id: subscription.id), effective: horizon,
            currency: .eur, charge: .init(target: Money(amounts[index], currency: .eur)))
        return try .init(
            subscription: subscription, rule: rule, recurrences: [.init(terms: terms, anchor: first)],
            terms: [price], access: [], reportingCurrency: .eur, horizon: horizon)
    }
}
