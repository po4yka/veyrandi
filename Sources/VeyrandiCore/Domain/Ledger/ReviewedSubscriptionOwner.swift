public import Foundation

public struct ReviewedSubscriptionOwner: Hashable, Sendable {
    public let plan: SubscriptionPlan
    public let original: SubscriptionPlan?
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let preparedAt: Date
    public init(
        plan: SubscriptionPlan, original: SubscriptionPlan?, basis: CalculationReadBasis,
        cutoff: FinancialDate, timeZoneIdentifier: String, preparedAt: Date
    ) throws {
        try plan.subscription.metadata.require(spaceID: basis.spaceID)
        try original?.subscription.metadata.require(spaceID: basis.spaceID)
        _ = try ScheduleClock(timeZoneIdentifier: timeZoneIdentifier)
        self.plan = plan; self.original = original; self.basis = basis; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier; self.preparedAt = preparedAt
    }
    func requireCurrentDay(at instant: Date) throws {
        guard try financialDay(preparedAt) == cutoff, try financialDay(instant) == cutoff
        else { throw DomainValidationError.conflict }
    }
    private func financialDay(_ instant: Date) throws -> FinancialDate {
        guard let day = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("subscription review clock")
        }
        return day
    }

}

extension LedgerBook {
    func requireSubscriptionReview(_ command: LedgerCommand, at instant: Date) throws {
        let reviews = command.operations.compactMap { operation -> ReviewedSubscriptionOwner? in
            if case .reviewedSubscription(let value) = operation { value } else { nil }
        }
        guard !reviews.isEmpty else { return }
        guard reviews.count == 1 else { throw DomainValidationError.conflict }
        let review = reviews[0]
        let payment = try isLinkedPayment(command, of: review)
        guard payment || (command.operations.count == 1 && generation == review.basis.storeGeneration) else {
            throw DomainValidationError.conflict
        }
        guard spaceID == review.basis.spaceID,
            planning.subscriptions.first(where: { $0.subscription.id == review.plan.subscription.id })
                == review.original
        else { throw DomainValidationError.conflict }
        try review.requireCurrentDay(at: instant)
    }

    private func isLinkedPayment(_ command: LedgerCommand, of review: ReviewedSubscriptionOwner) throws -> Bool {
        guard command.operations.count == 2, case .event(let event) = command.operations[0],
            case .reviewedSubscription = command.operations[1], let original = review.original,
            self.event(id: event.id) == nil, event.isLocalExpense, let link = review.plan.actualLinks.last,
            link.actual.id == event.components[0].id, link.share == event.components[0].amount
        else { return false }
        return try review.plan
            == SubscriptionPlan(
                subscription: original.subscription, rule: original.rule, recurrences: original.recurrences,
                terms: original.terms, access: original.access, reportingCurrency: original.reportingCurrency,
                horizon: original.horizon, actualLinks: original.actualLinks + [link])
    }
}
