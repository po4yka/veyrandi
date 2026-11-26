import Foundation
import VeyrandiCore

struct NativePlanPaymentRead {
    let payments: [NativePlanPayment]
    let inactive: [NativeInactiveLink]
    let events: [EntityID<LedgerEvent>: LedgerEvent]

    init(plan: NativePlan, ledger: LedgerBook, cutoff: FinancialDate, unused: Set<EntityID<EventComponent>>) throws {
        let events = Dictionary(uniqueKeysWithValues: ledger.events.map { ($0.id, $0) })
        let groups = Dictionary(grouping: plan.payments, by: \.component)
        var excluded: [UUID: NativeInactiveLink.Reason] = [:]
        for links in groups.values {
            guard let link = links.first else { continue }
            let event = events[link.event]
            if let event, event.dates.financialDate > cutoff { continue }
            guard let event, event.metadata.state.hasFinancialEffect,
                let part = event.components.first(where: {
                    $0.id == link.component && $0.metadata.state.hasFinancialEffect
                })
            else {
                for link in links { excluded[link.id.rawValue] = .removedRecord }
                continue
            }
            let reason = try Self.invalid(links: links, event: event, part: part, plan: plan, unused: unused)
            for link in links { excluded[link.id.rawValue] = reason }
        }
        let dated = plan.payments.filter { link in
            events[link.event].map { $0.dates.financialDate <= cutoff } == true && excluded[link.id.rawValue] == nil
        }
        excluded.merge(try Self.settlementIssues(dated, events: events)) { previous, _ in previous }
        self.events = events
        payments = dated.filter { excluded[$0.id.rawValue] == nil }
        inactive = plan.payments.compactMap { link in
            excluded[link.id.rawValue].map {
                .init(
                    id: link.id.rawValue, amount: link.amount, reason: $0,
                    recordDate: events[link.event]?.dates.financialDate)
            }
        }
    }

    private static func settlementIssues(
        _ dated: [NativePlanPayment], events: [EntityID<LedgerEvent>: LedgerEvent]
    ) throws -> [UUID: NativeInactiveLink.Reason] {
        var excluded: [UUID: NativeInactiveLink.Reason] = [:]
        let byStage = Dictionary(grouping: dated.filter { $0.stage != nil }, by: \.stage)
        for links in byStage.values {
            let outcomes = links.filter { $0.role != .payment }
            for (source, settlements) in Dictionary(
                grouping: outcomes, by: { events[$0.event]?.content.annotations.settles?.id })
            {
                guard let source, let first = settlements.first else {
                    for link in settlements { excluded[link.id.rawValue] = .changedRecord }
                    continue
                }
                let paid = links.filter { $0.role == .payment && $0.event == source }
                let zero = Money(.zero, currency: first.amount.currency)
                let covered = try paid.reduce(zero) { try $0.adding($1.amount) }
                let settled = try settlements.reduce(zero) { try $0.adding($1.amount) }
                if settled.amount > covered.amount {
                    for link in settlements { excluded[link.id.rawValue] = .changedRecord }
                }
            }
        }
        return excluded
    }

    private static func invalid(
        links: [NativePlanPayment], event: LedgerEvent, part: EventComponent,
        plan: NativePlan, unused: Set<EntityID<EventComponent>>
    ) throws -> NativeInactiveLink.Reason? {
        let matches = links.allSatisfy { link in
            guard link.event == event.id, link.amount.currency == part.amount.currency else { return false }
            switch link.role {
            case .payment:
                let refundable = plan.stages.first { $0.id == link.stage }?.refundable == true
                return part.purpose == (refundable ? .depositExposure : .expense)
            case .depositReturned: return part.purpose == .depositReturn
            case .depositRetained: return part.purpose == .retainedDeposit
            }
        }
        guard matches else { return .changedRecord }
        let total = try links.reduce(Money(.zero, currency: part.amount.currency)) { try $0.adding($1.amount) }
        return unused.contains(part.id) || total.amount > part.amount.amount ? .aboveRecord : nil
    }

    func addDeposits(to records: inout PlanActualRecords, stages: [NativePlanStage], metadata: RecordMetadata) throws {
        for stage in stages where stage.refundable {
            let stageLinks = payments.filter { $0.stage == stage.id }
            let paidByEvent = Dictionary(grouping: stageLinks.filter { $0.role == .payment }, by: \.event)
            let ordered = paidByEvent.sorted { $0.key.rawValue.uuidString < $1.key.rawValue.uuidString }
            for (source, shares) in ordered {
                guard let first = shares.first else { continue }
                let outcomes = stageLinks.filter {
                    $0.role != .payment && events[$0.event]?.content.annotations.settles?.id == source
                }
                let zero = Money(.zero, currency: first.amount.currency)
                func sum(_ links: [NativePlanPayment]) throws -> Money {
                    try links.reduce(zero) { try $0.adding($1.amount) }
                }
                let exposure = try DepositExposure(
                    id: .init(first.id.rawValue), metadata: metadata,
                    cost: .init(spaceID: metadata.spaceID, id: stage.depositCost),
                    payment: .init(spaceID: metadata.spaceID, id: first.component),
                    amounts: .init(
                        paid: sum(shares), returned: sum(outcomes.filter { $0.role == .depositReturned }),
                        retained: sum(outcomes.filter { $0.role == .depositRetained }), disputed: zero))
                records.exposures.append(exposure)
                for outcome in outcomes {
                    records.depositSettlements.append(
                        try .init(
                            id: .init(outcome.id.rawValue), metadata: metadata,
                            basis: .init(
                                exposure: .init(spaceID: metadata.spaceID, id: exposure.id),
                                actual: .init(spaceID: metadata.spaceID, id: outcome.component), share: outcome.amount,
                                kind: outcome.role == .depositReturned ? .returned : .retained)))
                }
            }
        }
    }
}
