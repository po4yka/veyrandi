/// One accepted noncash subscription owner. Recurrence, access and actual payments remain distinct.
public struct SubscriptionPlan: Hashable, Sendable {
    public let subscription: Subscription
    public let rule: RecurrenceRule
    public let recurrences: [AnchoredRecurrenceTerms]
    public let terms: [SubscriptionTerms]
    public let access: [ServiceInterval]
    public let actualLinks: [SubscriptionActualLink]
    public let reportingCurrency: Currency
    public let horizon: FinancialDateRange

    public init(
        subscription: Subscription, rule: RecurrenceRule, recurrences: [AnchoredRecurrenceTerms],
        terms: [SubscriptionTerms], access: [ServiceInterval], reportingCurrency: Currency,
        horizon: FinancialDateRange, actualLinks: [SubscriptionActualLink] = []
    ) throws {
        let space = subscription.metadata.spaceID
        try rule.metadata.require(spaceID: space)
        guard subscription.recurrence.id == rule.id, !recurrences.isEmpty, !terms.isEmpty,
            Set(rule.terms.map(\.id)) == Set(recurrences.map { $0.terms.id })
        else { throw DomainValidationError.invalidValue("subscription recurrence owner") }
        try PlanningValidation.unique(recurrences.map { $0.terms.id })
        try PlanningValidation.unique(terms.map(\.id)); try PlanningValidation.unique(access.map(\.id))
        try PlanningValidation.unique(actualLinks.map(\.id))
        for link in actualLinks {
            try link.metadata.require(spaceID: space)
            guard link.subscription.id == subscription.id else {
                throw DomainValidationError.missingReference("subscription actual owner")
            }
        }
        for value in recurrences { try value.terms.metadata.require(spaceID: space) }
        for value in terms {
            try value.metadata.require(spaceID: space)
            guard value.subscription.id == subscription.id else {
                throw DomainValidationError.missingReference("subscription terms owner")
            }
        }
        for value in access {
            try value.metadata.require(spaceID: space)
            guard value.subscription.id == subscription.id else {
                throw DomainValidationError.missingReference("subscription access owner")
            }
        }
        guard horizon.start.days(to: horizon.end) < 36600 else {
            throw DomainValidationError.outOfRange("subscription horizon")
        }
        let effective = terms.filter { $0.metadata.state.hasFinancialEffect }.sorted {
            $0.effective.start < $1.effective.start
        }
        for pair in zip(effective, effective.dropFirst()) where pair.0.effective.end >= pair.1.effective.start {
            throw DomainValidationError.invalidValue("overlapping subscription terms")
        }
        _ = try ObligationCalendar.expand(rule: rule, terms: recurrences, within: horizon)
        self.subscription = subscription; self.rule = rule; self.recurrences = recurrences
        self.terms = terms; self.access = access; self.reportingCurrency = reportingCurrency; self.horizon = horizon
        self.actualLinks = actualLinks
    }
}
