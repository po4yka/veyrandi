public import Foundation
public import VeyrandiCore

extension NativeSubscriptionEditing {
    /// The same plan with another profile: type, paying account, website, usage answer, or reminder. No charge,
    /// term, or state changes.
    public static func profile(
        _ original: SubscriptionPlan, profile: SubscriptionProfile, at instant: Date
    ) throws -> SubscriptionPlan {
        let owner = original.subscription
        guard owner.metadata.state != .archived else { throw DomainValidationError.conflict }
        let metadata = try RecordMetadata(
            spaceID: owner.metadata.spaceID, revision: owner.metadata.revision,
            createdAt: owner.metadata.createdAt, updatedAt: instant, state: owner.metadata.state)
        let subscription = try Subscription(
            id: owner.id, metadata: metadata, name: owner.name, recurrence: owner.recurrence,
            counterparty: owner.counterparty, profile: profile)
        return try .init(
            subscription: subscription, rule: original.rule, recurrences: original.recurrences,
            terms: original.terms, access: original.access, reportingCurrency: original.reportingCurrency,
            horizon: original.horizon, actualLinks: original.actualLinks)
    }

    /// Starts tracking an ended subscription again with the same identity: new terms from `change.dates.start`.
    /// Earlier terms, payments, and history stay. The plan horizon grows to the end of the new terms.
    public static func reactivate(
        _ original: SubscriptionPlan, change: NativeSubscriptionDatedChange, today: FinancialDate, at instant: Date
    ) throws -> SubscriptionPlan {
        guard original.subscription.metadata.state.isActive, !original.isLive(on: today),
            change.dates.start >= today
        else { throw DomainValidationError.conflict }
        let horizon = try FinancialDateRange(
            start: original.horizon.start, end: max(original.horizon.end, change.dates.end))
        let grown = try SubscriptionPlan(
            subscription: original.subscription, rule: original.rule, recurrences: original.recurrences,
            terms: original.terms, access: original.access, reportingCurrency: original.reportingCurrency,
            horizon: horizon, actualLinks: original.actualLinks)
        return try datedChange(grown, change: change, at: instant)
    }
}
