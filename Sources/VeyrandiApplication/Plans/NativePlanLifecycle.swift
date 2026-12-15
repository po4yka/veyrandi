public import Foundation
public import VeyrandiCore

public struct NativePlanCompletion: Hashable, Sendable {
    public let canComplete: Bool
    public let missingCosts: Set<EntityID<CostComponent>>
    public let unsettledStages: Set<EntityID<PaymentStage>>
}

public struct NativePlanUndo: Sendable {
    private let before: NativePlan?
    private let saved: NativePlan
    private let basis: CalculationReadBasis

    public init(before: NativePlan?, saved: NativePlan, basis: CalculationReadBasis) {
        self.before = before
        self.saved = saved
        self.basis = basis
    }

    public func available(in plans: [NativePlan], current: CalculationReadBasis?) -> Bool {
        current == basis && plans.contains(saved)
    }

    public func restore(in plans: inout [NativePlan], current: CalculationReadBasis?, at now: Date) throws {
        guard current == basis, let index = plans.firstIndex(of: saved) else {
            throw DomainValidationError.conflict
        }
        if var before {
            guard before.id == saved.id else { throw DomainValidationError.conflict }
            before.updatedAt = max(now, saved.updatedAt)
            plans[index] = before
        } else {
            plans.remove(at: index)
        }
    }
}

public enum NativePlanLifecycle {
    public static func transition(
        _ plan: NativePlan, to status: NativePlanStatus, reason: String?, at instant: Date
    ) throws -> NativePlan {
        let closed = plan.status == .completed || plan.status == .cancelled
        guard status != .completed, status != plan.status, !closed || status == .active || status == .draft else {
            throw DomainValidationError.invalidState("plan transition")
        }
        return try record(plan, status: status, reason: reason, at: instant)
    }

    public static func complete(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, at instant: Date
    ) throws -> NativePlan {
        guard plan.status != .completed, plan.status != .cancelled else {
            throw DomainValidationError.invalidState("plan transition")
        }
        guard try completion(plan, read: read, cutoff: cutoff).canComplete else {
            throw DomainValidationError.invalidState("plan completion")
        }
        return try record(plan, status: .completed, reason: nil, at: instant)
    }

    private static func record(
        _ plan: NativePlan, status: NativePlanStatus, reason: String?, at instant: Date
    ) throws -> NativePlan {
        var next = plan
        next.status = status
        next.history.append(.init(status: status, reason: reason, at: instant))
        next.updatedAt = max(instant, plan.createdAt)
        try NativePlanRules.validate(next)
        return next
    }

    public static func completion(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> NativePlanCompletion {
        let currency = plan.currency ?? .eur
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: currency, rates: [])
        let input = try NativePlanProjection.completionInput(plan, read: read, cutoff: cutoff)
        let result = try PlanCompletionEngine.evaluate(input, context: context, current: read.basis)
        guard let value = result.value else {
            throw DomainValidationError.invalidState("plan completion")
        }
        let seen = Set(input.records.stages.map(\.id))
        let counted = plan.keepingPayments(of: read.ledger.keptEventIDs)
        let loose = try plan.stages.filter { stage in
            let paid = try counted.payments.filter { $0.stage == stage.id && $0.role == .payment }
                .reduce(Money(.zero, currency: stage.amount.currency)) { try $0.adding($1.amount) }
            return !seen.contains(stage.id) && !plan.waivedStages.contains(stage.id)
                && paid.amount < stage.amount.amount
        }
        return .init(
            canComplete: value.canComplete && loose.isEmpty, missingCosts: value.missingFulfilment,
            unsettledStages: value.unsettledStages.union(loose.map(\.id)))
    }
}

extension NativePlanProjection {
    private static func paidCoverage(
        _ links: [NativePlanPayment], metadata: RecordMetadata, obligation: ScopedReference<Obligation>
    ) throws -> [PaidCoverage] {
        try links.map { link in
            try PaidCoverage(
                metadata: metadata, obligation: obligation,
                actualComponent: .init(spaceID: metadata.spaceID, id: link.component),
                amounts: .init(obligationMoney: link.amount, actualMoney: link.amount))
        }
    }

    static func completionInput(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> PlanCompletionInput {
        let spaceID = read.ledger.spaceID
        let cost = try input(plan, option: plan.selectedOption, spaceID: spaceID)
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: plan.createdAt)
        let owner = ScopedReference<PlannedSpending>(spaceID: spaceID, id: cost.plan.id)
        var records = PlanCompletionRecords()
        records.variants = cost.variants
        records.selectedVariants = cost.selected
        records.costs = cost.components
        let deposits = cost.components.filter { $0.definition.kind == .deposit }.map(\.id)
        records.fulfilment = try (Set(deposits).union(plan.fulfilledCosts)).compactMap { id in
            guard cost.components.contains(where: { $0.id == id }) else { return nil }
            return try ComponentFulfilment(
                id: .init(id.rawValue), metadata: metadata, component: .init(spaceID: spaceID, id: id),
                status: .fulfilled)
        }
        let carrier = cost.components.first { $0.definition.required && $0.definition.kind != .deposit }?.id
        let parts = read.ledger.events.flatMap { event in event.components.map { ($0, event) } }
        for stage in plan.stages {
            guard let component = stage.refundable ? stage.depositCost : carrier else { continue }
            let terms = try ObligationTerms(
                direction: .payable, due: stage.amount, dueDate: stage.dueDate ?? cutoff, owner: .plan(owner))
            let obligation = try Obligation(id: .init(stage.id.rawValue), metadata: metadata, terms: terms)
            let reference = ScopedReference<Obligation>(spaceID: spaceID, id: obligation.id)
            let links = plan.payments.filter { $0.stage == stage.id && $0.role == .payment }
            var available: [ScopedReference<EventComponent>: Money] = [:]
            var dates: [ScopedReference<EventComponent>: FinancialDate] = [:]
            var removed: Set<ScopedReference<EventComponent>> = []
            for (part, event) in parts where links.contains(where: { $0.component == part.id }) {
                let actual = ScopedReference<EventComponent>(spaceID: spaceID, id: part.id)
                if !event.metadata.state.hasFinancialEffect { removed.insert(actual) }
                available[actual] = part.amount
                dates[actual] = event.dates.financialDate
            }
            let coverage = try paidCoverage(links, metadata: metadata, obligation: reference)
            let counted = links.filter { !removed.contains(.init(spaceID: spaceID, id: $0.component)) }
            let paid = try counted.reduce(Money(.zero, currency: stage.amount.currency)) { try $0.adding($1.amount) }
            let open = try stage.amount.subtracting(paid)
            let waived = plan.waivedStages.contains(stage.id) && !open.amount.isNegative && !open.amount.isZero
            let item = try ObligationCalendar.status(
                obligation: obligation, coverage: coverage,
                actuals: .init(available: available, dates: dates, removed: removed),
                settlement: .init(waived: waived ? open : nil), asOf: cutoff)
            records.obligations.append(try .init(obligation: obligation, item: item))
            records.stages.append(
                try PaymentStage(
                    id: stage.id, metadata: metadata, component: .init(spaceID: spaceID, id: component),
                    obligation: reference, dueDate: stage.dueDate ?? cutoff))
        }
        return .init(plan: cost.plan, records: records)
    }
}
