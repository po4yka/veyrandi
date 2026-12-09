public import Foundation
public import VeyrandiCore

extension NativeSubscriptionEditing {
    public static func applyStart(
        _ original: SubscriptionPlan, from choice: NativeSubscriptionApplyFrom, chosen: FinancialDate,
        today: FinancialDate
    ) throws -> FinancialDate {
        let earliest = editStart(original, today: today)
        switch choice {
        case .today: return earliest
        case .date: return max(chosen, earliest)
        case .nextCharge:
            return max(try NativeSubscriptionStatus.nextCharge(original, after: today) ?? earliest, earliest)
        }
    }

    public static func range(low: Money, estimate: Money, high: Money) throws -> EstimateRange {
        guard low.currency == estimate.currency, high.currency == estimate.currency,
            low.amount <= estimate.amount, estimate.amount <= high.amount
        else { throw DomainValidationError.invalidValue("subscription price range") }
        return try .init(low: low, target: estimate, high: high)
    }

    public static func canUndo(_ accepted: SubscriptionPlan, restoring earlier: SubscriptionPlan) -> Bool {
        let retired =
            Set(accepted.terms.filter { !$0.metadata.state.hasFinancialEffect }.map(\.id.rawValue))
            .union(accepted.recurrences.filter { !$0.terms.metadata.state.hasFinancialEffect }.map(\.terms.id.rawValue))
        let used =
            Set(earlier.terms.filter { $0.metadata.state.hasFinancialEffect }.map(\.id.rawValue))
            .union(earlier.recurrences.filter { $0.terms.metadata.state.hasFinancialEffect }.map(\.terms.id.rawValue))
        return retired.isDisjoint(with: used)
    }

    public static func undo(
        _ accepted: SubscriptionPlan, restoring earlier: SubscriptionPlan, at instant: Date
    ) throws -> SubscriptionPlan {
        let owner = earlier.subscription
        guard accepted.subscription.id == owner.id, accepted.rule.id == earlier.rule.id else {
            throw DomainValidationError.conflict
        }
        let metadata = try RecordMetadata(
            spaceID: owner.metadata.spaceID, revision: accepted.subscription.metadata.revision,
            createdAt: owner.metadata.createdAt, updatedAt: max(instant, owner.metadata.createdAt),
            state: owner.metadata.state)
        let subscription = try Subscription(
            id: owner.id, metadata: metadata, name: owner.name, recurrence: owner.recurrence,
            counterparty: owner.counterparty, profile: owner.profile)
        return try .init(
            subscription: subscription, rule: accepted.rule.name == earlier.rule.name ? accepted.rule : earlier.rule,
            recurrences: earlier.recurrences, terms: earlier.terms, access: earlier.access,
            reportingCurrency: earlier.reportingCurrency, horizon: earlier.horizon, actualLinks: earlier.actualLinks)
    }
}
