import Foundation

extension LedgerCommandWorkingRead {
    private func subscriptionChildMetadata(
        _ value: RecordMetadata, previous: RecordMetadata?, reviewedAt: Date, at instant: Date
    ) throws -> RecordMetadata {
        if let previous, !previous.state.hasFinancialEffect, previous.state != value.state {
            throw DomainValidationError.invalidState("retired subscription child state")
        }
        guard !value.state.hasFinancialEffect else {
            return try rebasedMetadata(value, previous: previous, at: instant)
        }
        guard let previous else { throw DomainValidationError.invalidState("direct removed record") }
        if value.state != previous.state {
            guard previous.state.hasFinancialEffect, case .trashed(let removedAt) = value.state,
                removedAt == reviewedAt
            else { throw DomainValidationError.invalidState("subscription child retirement instant") }
        }
        return try rebasedMetadata(value, previous: previous, at: instant, state: value.state)
    }
    /// Delete permanently: only an archived subscription moves to the trash, and a deleted one never changes.
    private func subscriptionRemoval(_ value: SubscriptionPlan, previous old: SubscriptionPlan?) throws
        -> LifecycleState?
    {
        if let previous = old?.subscription.metadata.state, !previous.hasFinancialEffect {
            throw DomainValidationError.invalidState("deleted subscription")
        }
        if case .trashed = value.subscription.metadata.state, old?.subscription.metadata.state == .archived {
            return value.subscription.metadata.state
        }
        return nil
    }
    mutating func updateSubscription(_ value: SubscriptionPlan, reviewedAt: Date, at instant: Date) throws {
        let old = subscriptions.first { $0.subscription.id == value.subscription.id }
        if let old {
            guard value.rule.id == old.rule.id, value.subscription.recurrence == old.subscription.recurrence,
                Set(old.recurrences.map { $0.terms.id }).isSubset(of: Set(value.recurrences.map { $0.terms.id })),
                Set(old.terms.map(\.id)).isSubset(of: Set(value.terms.map(\.id))),
                Set(old.access.map(\.id)).isSubset(of: Set(value.access.map(\.id)))
            else { throw DomainValidationError.invalidState("retained subscription identities") }
        }
        let links = try subscriptionLinks(value, previous: old, reviewedAt: reviewedAt, at: instant)
        let removal = try subscriptionRemoval(value, previous: old)
        let subscription = try Subscription(
            id: value.subscription.id,
            metadata: rebasedMetadata(
                value.subscription.metadata, previous: old?.subscription.metadata, at: instant, state: removal),
            name: value.subscription.name, recurrence: value.subscription.recurrence,
            counterparty: value.subscription.counterparty, profile: value.subscription.profile)
        let rule = try RecurrenceRule(
            id: value.rule.id,
            metadata: rebasedMetadata(value.rule.metadata, previous: old?.rule.metadata, at: instant),
            name: value.rule.name, terms: value.rule.terms)
        let recurrences = try subscriptionRecurrences(
            value.recurrences, previous: old, reviewedAt: reviewedAt, at: instant)
        let terms = try value.terms.map { term in
            try SubscriptionTerms(
                id: term.id,
                metadata: subscriptionChildMetadata(
                    term.metadata, previous: old?.terms.first { $0.id == term.id }?.metadata,
                    reviewedAt: reviewedAt, at: instant),
                subscription: term.subscription, effective: term.effective, currency: term.currency, charge: term.charge
            )
        }
        let access = try value.access.map { interval in
            try ServiceInterval(
                id: interval.id,
                metadata: rebasedMetadata(
                    interval.metadata, previous: old?.access.first { $0.id == interval.id }?.metadata, at: instant),
                subscription: interval.subscription, dates: interval.dates, kind: interval.kind)
        }
        let accepted = try SubscriptionPlan(
            subscription: subscription, rule: rule, recurrences: recurrences,
            terms: terms, access: access, reportingCurrency: value.reportingCurrency, horizon: value.horizon,
            actualLinks: links)
        subscriptions.upsert(accepted, id: \.subscription.id)
    }

    private func subscriptionRecurrences(
        _ recurrences: [AnchoredRecurrenceTerms], previous: SubscriptionPlan?, reviewedAt: Date, at instant: Date
    ) throws -> [AnchoredRecurrenceTerms] {
        try recurrences.map { entry in
            let old = previous?.recurrences.first { $0.terms.id == entry.terms.id }?.terms.metadata
            return AnchoredRecurrenceTerms(
                terms: try RecurrenceTerms(
                    id: entry.terms.id,
                    metadata: subscriptionChildMetadata(
                        entry.terms.metadata, previous: old, reviewedAt: reviewedAt, at: instant),
                    effective: entry.terms.effective, settings: entry.terms.settings, pauses: entry.terms.pauses),
                anchor: entry.anchor)
        }
    }

    private func subscriptionLinks(
        _ value: SubscriptionPlan, previous: SubscriptionPlan?, reviewedAt: Date, at instant: Date
    ) throws -> [SubscriptionActualLink] {
        let previousLinks = Dictionary(uniqueKeysWithValues: (previous?.actualLinks ?? []).map { ($0.id, $0) })
        return try value.actualLinks.map { link in
            let old = previousLinks[link.id]
            if old != link && link.metadata.state.hasFinancialEffect {
                guard value.subscription.metadata.state.hasFinancialEffect,
                    let actual = events.lazy.filter({ $0.metadata.state.hasFinancialEffect })
                        .flatMap(\.components).first(where: { $0.id == link.actual.id }),
                    value.acceptsCharge(actual), link.share.currency == actual.amount.currency,
                    link.share.amount <= actual.amount.amount
                else { throw DomainValidationError.invalidValue("subscription actual association") }
            }
            return try SubscriptionActualLink(
                id: link.id,
                metadata: subscriptionChildMetadata(
                    link.metadata, previous: old?.metadata, reviewedAt: reviewedAt, at: instant),
                subscription: link.subscription, actual: link.actual, share: link.share)
        }
    }
}
