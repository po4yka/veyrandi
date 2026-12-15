import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateRepeatingPayment(_ value: RepeatingPaymentPlan, at instant: Date) throws {
        let old = repeatingPayments.first { $0.payment.id == value.payment.id }
        if let old {
            let kept = old.occurrences.filter { entry in
                guard case .actual(let record) = entry.outcome else { return true }
                return events.contains { $0.id == record.id && $0.metadata.state.hasFinancialEffect }
            }
            guard value.rule.id == old.rule.id, value.payment.direction == old.payment.direction,
                Set(old.terms.map(\.recurrence.terms.id)).isSubset(of: Set(value.terms.map(\.recurrence.terms.id))),
                Set(kept.map(\.id)).isSubset(of: Set(value.occurrences.map(\.id))),
                Set(old.obligations.map(\.id)).isSubset(of: Set(value.obligations.map(\.id))),
                Set(old.coverage.map(\.id)).isSubset(of: Set(value.coverage.map(\.id)))
            else { throw DomainValidationError.invalidState("retained repeating payment identities") }
        }
        let accepted = try RepeatingPaymentPlan(
            payment: .init(
                id: value.payment.id,
                metadata: revisionRules.rebasedMetadata(
                    value.payment.metadata, previous: old?.payment.metadata, at: instant),
                direction: value.payment.direction, rule: value.payment.rule, lastDay: value.payment.lastDay),
            rule: .init(
                id: value.rule.id,
                metadata: revisionRules.rebasedMetadata(value.rule.metadata, previous: old?.rule.metadata, at: instant),
                name: value.rule.name, terms: value.rule.terms),
            terms: value.terms.map { try rebased($0, old: old, at: instant) },
            overrides: value.overrides,
            occurrences: value.occurrences.map { try rebased($0, old: old, at: instant) },
            obligations: value.obligations.map { try rebased($0, old: old, at: instant) },
            coverage: value.coverage.map { try rebased($0, old: old, at: instant) })
        repeatingPayments.upsert(accepted, id: \.payment.id)
        try requireCoverageFits(accepted, old: old)
    }

    private func rebased(
        _ value: RepeatingPaymentTerms, old: RepeatingPaymentPlan?, at instant: Date
    ) throws -> RepeatingPaymentTerms {
        let previous = old?.terms.first { $0.recurrence.terms.id == value.recurrence.terms.id }
        guard previous != value else { return value }
        let terms = value.recurrence.terms
        return try .init(
            recurrence: .init(
                terms: .init(
                    id: terms.id,
                    metadata: revisionRules.rebasedMetadata(
                        terms.metadata, previous: previous?.recurrence.terms.metadata, at: instant),
                    effective: terms.effective, settings: terms.settings, pauses: terms.pauses),
                anchor: value.recurrence.anchor),
            amount: value.amount, isEstimate: value.isEstimate, account: value.account,
            category: value.category, note: value.note)
    }

    private func rebased(_ value: Occurrence, old: RepeatingPaymentPlan?, at instant: Date) throws -> Occurrence {
        let previous = old?.occurrences.first { $0.id == value.id }
        guard previous != value else { return value }
        return try .init(
            id: value.id,
            metadata: revisionRules.rebasedMetadata(value.metadata, previous: previous?.metadata, at: instant),
            key: value.key, outcome: value.outcome)
    }

    private func rebased(_ value: Obligation, old: RepeatingPaymentPlan?, at instant: Date) throws -> Obligation {
        let previous = old?.obligations.first { $0.id == value.id }
        guard previous != value else { return value }
        return try .init(
            id: value.id,
            metadata: revisionRules.rebasedMetadata(value.metadata, previous: previous?.metadata, at: instant),
            terms: value.terms)
    }

    private func rebased(_ value: PaidCoverage, old: RepeatingPaymentPlan?, at instant: Date) throws -> PaidCoverage {
        let previous = old?.coverage.first { $0.id == value.id }
        guard previous != value else { return value }
        return try .init(
            id: value.id,
            metadata: revisionRules.rebasedMetadata(
                value.metadata, previous: previous?.metadata, at: instant, state: value.metadata.state),
            obligation: value.obligation, actualComponent: value.actualComponent, amounts: value.amounts)
    }

    private func requireOccurrenceRecordsFit(_ plan: RepeatingPaymentPlan, old: RepeatingPaymentPlan?) throws {
        let earlierOccurrences = Set(old?.occurrences ?? [])
        for occurrence in plan.occurrences
        where occurrence.metadata.state.hasFinancialEffect && !earlierOccurrences.contains(occurrence) {
            guard case .actual(let reference) = occurrence.outcome,
                let event = events.first(where: { $0.id == reference.id && $0.metadata.state.hasFinancialEffect })
            else { continue }
            guard event.components.contains(where: { $0.purpose == plan.payment.direction.purpose }) else {
                throw DomainValidationError.missingReference("repeating payment record")
            }
            for component in event.components {
                let used = try RepeatingPaymentPlan.usedAmount(of: component, event: event, in: repeatingPayments)
                guard used.amount <= component.amount.amount else {
                    throw DomainValidationError.outOfRange("repeating payment record amount")
                }
            }
        }
    }

    private func requireCoverageFits(_ plan: RepeatingPaymentPlan, old: RepeatingPaymentPlan?) throws {
        try requireOccurrenceRecordsFit(plan, old: old)
        let earlier = Set(old?.coverage ?? [])
        for link in plan.coverage where link.metadata.state.hasFinancialEffect && !earlier.contains(link) {
            guard
                let event = events.first(where: { event in
                    event.metadata.state.hasFinancialEffect
                        && event.components.contains { $0.id == link.actualComponent.id }
                }),
                let component = event.components.first(where: { $0.id == link.actualComponent.id }),
                component.purpose == plan.payment.direction.purpose
            else { throw DomainValidationError.missingReference("repeating payment record") }
            try link.amounts.actualMoney.require(currency: component.amount.currency)
            let used = try RepeatingPaymentPlan.usedAmount(of: component, event: event, in: repeatingPayments)
            guard used.amount <= component.amount.amount else {
                throw DomainValidationError.outOfRange("repeating payment record amount")
            }
            guard let obligation = plan.obligations.first(where: { $0.id == link.obligation.id }) else {
                throw DomainValidationError.missingReference("repeating payment obligation")
            }
            let total = try coveredTotal(obligation, in: plan)
            guard try total.compared(to: ExactRational(obligation.terms.due.amount)) != .orderedDescending else {
                throw DomainValidationError.outOfRange("repeating payment coverage")
            }
        }
        let earlierDue = Dictionary(
            (old?.obligations ?? []).map { ($0.id, $0.terms.due) }, uniquingKeysWith: { first, _ in first })
        for obligation in plan.obligations where obligation.metadata.state.hasFinancialEffect {
            guard let before = earlierDue[obligation.id], before != obligation.terms.due else { continue }
            let total = try coveredTotal(obligation, in: plan)
            guard try total.compared(to: ExactRational(obligation.terms.due.amount)) != .orderedDescending else {
                throw DomainValidationError.repeatingPaymentDueBelowLinks
            }
        }
    }

    private func coveredTotal(_ obligation: Obligation, in plan: RepeatingPaymentPlan) throws -> ExactRational {
        let paid = try RepeatingPaymentPlan.paidCoverage(in: repeatingPayments, events: events)
        var total = ExactRational.zero
        for value in plan.coverage
        where value.metadata.state.hasFinancialEffect && value.obligation.id == obligation.id {
            try value.amounts.obligationMoney.require(currency: obligation.terms.due.currency)
            guard let part = paid[value.id] else { continue }
            let share = try ExactRational(part.amount).divided(by: ExactRational(value.amounts.actualMoney.amount))
            total = try total.adding(ExactRational(value.amounts.obligationMoney.amount).multiplied(by: share))
        }
        return total
    }
}

extension DomainValidationError {
    public static let repeatingPaymentDueBelowLinks = outOfRange("repeating payment due below its links")
}

extension LedgerBook {
    func validateRepeatingPayments() throws {
        let owners = planning.repeatingPayments
        try DomainValidation.unique(owners.map(\.payment.id))
        try DomainValidation.unique(owners.map(\.rule.id))
        try DomainValidation.unique(owners.flatMap { $0.terms.map(\.recurrence.terms.id) })
        try DomainValidation.unique(owners.flatMap { $0.occurrences.map(\.id) })
        try DomainValidation.unique(owners.flatMap { $0.obligations.map(\.id) })
        try DomainValidation.unique(owners.flatMap { $0.coverage.map(\.id) })
        let unitCurrencies = Dictionary(units.map { ($0.id, $0.currency) }, uniquingKeysWith: { first, _ in first })
        let categoryIDs = Set(catalog.categories.map(\.id))
        for owner in owners {
            try owner.payment.metadata.require(spaceID: spaceID)
            for terms in owner.terms {
                guard let currency = unitCurrencies[terms.account.id] else {
                    throw DomainValidationError.missingReference("repeating payment account")
                }
                try terms.amount.require(currency: currency)
                if let category = terms.category, !categoryIDs.contains(category.id) {
                    throw DomainValidationError.missingReference("repeating payment category")
                }
            }
        }
    }
}
