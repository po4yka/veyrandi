import VeyrandiCore

enum NativeOverviewUpcomingProjection {
    static func calculate(read: FinancialEngineRead, query: NativeOverviewQuery) throws -> [NativeOverviewUpcoming] {
        let horizon = try FinancialDateRange(start: query.today, end: query.today.adding(days: 13))
        var result: [NativeOverviewUpcoming] = []
        for plan in read.ledger.planning.subscriptions where plan.subscription.metadata.state.isActive {
            let slots = try ObligationCalendar.expand(rule: plan.rule, terms: plan.recurrences, within: horizon)
            for slot in slots where horizon.contains(slot.dueDate) {
                switch slot.state {
                case .planned, .existing(.pending), .existing(.failed): break
                default: continue
                }
                let price = plan.terms.first {
                    $0.metadata.state.hasFinancialEffect && $0.effective.contains(slot.key.slot)
                }
                result.append(
                    .init(
                        id: "subscription:\(plan.subscription.id.rawValue):\(slot.key.slot)", date: slot.dueDate,
                        title: plan.subscription.name, amount: slot.amountOverride ?? price?.charge.target,
                        kind: .subscription, subscriptionID: plan.subscription.id, eventID: nil, recordPurpose: nil,
                        isEstimated: slot.amountOverride == nil
                            && price.map {
                                $0.charge.target == nil || $0.charge.low != $0.charge.target
                                    || $0.charge.high != $0.charge.target
                            } == true,
                        identity: .subscription(plan.subscription, in: read.ledger)))
            }
        }
        result += try planned(read: read, horizon: horizon, today: query.today)
        for event in read.ledger.events where event.metadata.state.hasFinancialEffect {
            guard event.dates.financialDate > query.today, horizon.contains(event.dates.financialDate) else { continue }
            let purposes = Set(event.components.map(\.purpose))
            let purpose = purposes.count == 1 ? purposes.first : nil
            let amounts = event.components.map(\.amount)
            let amount: Money?
            let sameCurrency =
                amounts.first.map { first in amounts.allSatisfy { $0.currency == first.currency } } ?? false
            let monetaryPurpose = purpose.map { [.expense, .income, .refund, .fee, .interest].contains($0) } ?? false
            if monetaryPurpose, sameCurrency, let first = amounts.first {
                amount = try amounts.reduce(Money(.zero, currency: first.currency)) { try $0.adding($1) }
            } else {
                amount = nil
            }
            result.append(
                .init(
                    id: "recorded:\(event.id.rawValue)", date: event.dates.financialDate,
                    title: event.content.note ?? "Recorded transaction", amount: amount, kind: .recorded,
                    subscriptionID: nil, eventID: event.id, recordPurpose: purpose, isEstimated: false,
                    identity: .record(event, in: read.ledger)))
        }
        return result.sorted { $0.date == $1.date ? $0.id < $1.id : $0.date < $1.date }
    }

    private static func planned(
        read: FinancialEngineRead, horizon: FinancialDateRange, today: FinancialDate
    ) throws -> [NativeOverviewUpcoming] {
        try NativeOccurrenceAgenda.occurrences(in: read.ledger, window: horizon, asOf: today)
            .filter { $0.isOpen && $0.unlinked.isPositive && horizon.contains($0.dueDate) }
            .map { occurrence in
                let category = read.ledger.catalog.categories.first { $0.id == occurrence.category?.id }
                return .init(
                    id: "planned:\(occurrence.id)", date: occurrence.dueDate, title: occurrence.name,
                    amount: occurrence.unlinked, kind: .planned, subscriptionID: nil, eventID: nil,
                    recordPurpose: occurrence.isIncome ? .income : nil, isEstimated: occurrence.isEstimate,
                    identity: category.map(NativeEntityIdentity.of) ?? .uncategorized)
            }
    }
}
