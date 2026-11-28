public import VeyrandiCore

public struct NativeLifeTimeRefunds: Sendable {
    private struct Coverage: Sendable {
        let received: Money
        let linked: [(credited: Money, purchase: Money, date: FinancialDate)]
    }

    private var coverage: [EntityID<EventComponent>: Coverage] = [:]

    public init(events: [LedgerEvent]) {
        let refunds = events.filter { !$0.content.annotations.refundLinks.isEmpty }
        guard !refunds.isEmpty else { return }
        var dates: [EntityID<EventComponent>: FinancialDate] = [:]
        for event in events {
            for component in event.components where component.purpose == .expense {
                dates[component.id] = event.dates.financialDate
            }
        }
        for event in refunds {
            let groups = Dictionary(grouping: event.content.annotations.refundLinks, by: \.refund.id)
            for component in event.components where component.purpose == .refund {
                let linked = (groups[component.id] ?? []).compactMap { link -> (Money, Money, FinancialDate)? in
                    guard link.metadata.state.hasFinancialEffect, let purchase = link.purchase,
                        let basis = link.allocation.coverageBasis, let date = dates[purchase.id]
                    else { return nil }
                    return (link.amount, basis.purchaseMoney, date)
                }
                if !linked.isEmpty { coverage[component.id] = Coverage(received: component.amount, linked: linked) }
            }
        }
    }

    public func parts(
        component: EntityID<EventComponent>, original: Money, date: FinancialDate,
        share: ExactRational = .one, category: EntityID<VeyrandiCore.Category>? = nil
    ) throws -> [NativeLifeTimePart] {
        let portion = try ExactRational(original.amount).multiplied(by: share)
        guard let coverage = coverage[component] else {
            return [.init(kind: .refund, amount: portion, currency: original.currency, date: date, category: category)]
        }
        try original.require(currency: coverage.received.currency)
        let fraction = try portion.divided(by: ExactRational(coverage.received.amount))
        var uncovered = coverage.received
        var result: [NativeLifeTimePart] = []
        for link in coverage.linked {
            uncovered = try uncovered.subtracting(link.credited)
            result.append(
                .init(
                    kind: .refund, amount: try ExactRational(link.purchase.amount).multiplied(by: fraction),
                    currency: link.purchase.currency, date: link.date, category: category))
        }
        if !uncovered.isZero {
            result.append(
                .init(
                    kind: .refund, amount: try ExactRational(uncovered.amount).multiplied(by: fraction),
                    currency: uncovered.currency, date: date, category: category))
        }
        return result
    }
}

extension NativeLifeTime {
    public func refundValue(
        component: EventComponent, on date: FinancialDate, refunds: NativeLifeTimeRefunds
    ) throws -> Result<NativeLifeTimeValue, LifeTimeGap> {
        let parts = try refunds.parts(component: component.id, original: component.amount, date: date)
        var total = ExactRational.zero
        for part in parts {
            switch try equivalent(of: Money(.one, currency: part.currency), on: part.date) {
            case .failure(let gap): return .failure(gap)
            case .success(let one):
                total = try total.adding(one.hours.multiplied(by: part.amount))
            }
        }
        return .success(try NativeLifeTimeValue(hours: total))
    }
}
