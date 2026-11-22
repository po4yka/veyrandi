extension LedgerRestoreMapper {
    func subscriptionPlan(_ value: SubscriptionPlan) throws -> SubscriptionPlan {
        let subscription = try Subscription(
            id: id(value.subscription.id), metadata: metadata(value.subscription.metadata),
            name: value.subscription.name, recurrence: reference(value.subscription.recurrence),
            counterparty: value.subscription.counterparty.map(reference),
            profile: value.subscription.profile.referencing(
                paymentAccount: value.subscription.profile.paymentAccount.map(reference),
                category: value.subscription.profile.category.map(reference)))
        let rule = try RecurrenceRule(
            id: id(value.rule.id), metadata: metadata(value.rule.metadata), name: value.rule.name,
            terms: value.rule.terms.map(reference))
        let recurrences = try value.recurrences.map { entry in
            AnchoredRecurrenceTerms(
                terms: try .init(
                    id: id(entry.terms.id), metadata: metadata(entry.terms.metadata),
                    effective: entry.terms.effective, settings: entry.terms.settings, pauses: entry.terms.pauses),
                anchor: entry.anchor)
        }
        let terms = try value.terms.map { term in
            try SubscriptionTerms(
                id: id(term.id), metadata: metadata(term.metadata),
                subscription: reference(term.subscription), effective: term.effective, currency: term.currency,
                charge: term.charge)
        }
        let access = try value.access.map { interval in
            try ServiceInterval(
                id: id(interval.id), metadata: metadata(interval.metadata),
                subscription: reference(interval.subscription), dates: interval.dates, kind: interval.kind)
        }
        let links = try value.actualLinks.map { link in
            try SubscriptionActualLink(
                id: id(link.id), metadata: metadata(link.metadata), subscription: reference(link.subscription),
                actual: reference(link.actual), share: link.share)
        }
        return try .init(
            subscription: subscription, rule: rule, recurrences: recurrences, terms: terms,
            access: access, reportingCurrency: value.reportingCurrency, horizon: value.horizon, actualLinks: links)
    }
}
