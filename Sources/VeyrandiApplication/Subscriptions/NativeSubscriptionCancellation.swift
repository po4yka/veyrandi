public import Foundation
public import VeyrandiCore

/// The cancel flow, Keep, Delete permanently, Undo, and the first day of a price edit.
extension NativeSubscriptionEditing {
    /// The day a price edit starts. Next charge is the first charge after today; with no charge left it is today.
    /// The day is never before the edit start that Core allows.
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

    /// A charge range: lowest, estimate, highest, each in the same currency and in that order.
    public static func range(low: Money, estimate: Money, high: Money) throws -> EstimateRange {
        guard low.currency == estimate.currency, high.currency == estimate.currency,
            low.amount <= estimate.amount, estimate.amount <= high.amount
        else { throw DomainValidationError.invalidValue("subscription price range") }
        return try .init(low: low, target: estimate, high: high)
    }

    /// Undo of a saved change: the earlier plan again, on top of the revision that the change saved. Recorded
    /// payments are not part of a plan, so they stay.
    /// Undo is possible when the saved change retired no term that the earlier plan still uses.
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

    /// Cancel ends the terms after its day and keeps the day; Keep runs the terms to the end of the horizon again;
    /// Delete removes an archived subscription.
    static func cancellation(
        _ original: SubscriptionPlan, action: NativeSubscriptionLifecycle, at instant: Date
    ) throws -> SubscriptionPlan {
        let owner = original.subscription
        var state = owner.metadata.state
        var terms = original.terms
        var recurrences = original.recurrences
        var profile = owner.profile
        switch action {
        case .cancel(let through):
            guard state.isActive, original.horizon.contains(through) else { throw DomainValidationError.conflict }
            let live = terms.filter { $0.metadata.state.hasFinancialEffect }
            let schedules = recurrences.filter { $0.terms.metadata.state.hasFinancialEffect }
            let end = (live.map(\.effective.end) + schedules.map(\.terms.effective.end)).max() ?? through
            // Keep restores only ends: a later term or a pause after the day would be lost, so it cannot be kept.
            let reversible =
                !live.contains { $0.effective.start > through }
                && !schedules.contains { $0.terms.effective.start > through }
                && !schedules.flatMap(\.terms.pauses).contains { $0.end > through }
            terms = try terms.map { try trim($0, through: through, at: instant) }
            recurrences = try recurrences.map { try trim($0, through: through, at: instant) }
            profile = try profile.with(
                cancellation: .some(.init(day: through, previousEnd: max(end, through), reversible: reversible)))
        case .keep:
            guard state.isActive, let cancel = profile.cancellation, cancel.reversible else {
                throw DomainValidationError.conflict
            }
            terms = try terms.map { try extend($0, from: cancel.day, to: cancel.previousEnd) }
            recurrences = try recurrences.map { try extend($0, from: cancel.day, to: cancel.previousEnd) }
            profile = try profile.with(cancellation: .some(nil))
        case .delete:
            guard state == .archived else { throw DomainValidationError.conflict }
            state = .trashed(removedAt: instant)
        default: throw DomainValidationError.conflict
        }
        let metadata = try RecordMetadata(
            spaceID: owner.metadata.spaceID, revision: owner.metadata.revision,
            createdAt: owner.metadata.createdAt, updatedAt: instant, state: state)
        let subscription = try Subscription(
            id: owner.id, metadata: metadata, name: owner.name,
            recurrence: owner.recurrence, counterparty: owner.counterparty, profile: profile)
        return try .init(
            subscription: subscription, rule: original.rule, recurrences: recurrences,
            terms: terms, access: original.access, reportingCurrency: original.reportingCurrency,
            horizon: original.horizon, actualLinks: original.actualLinks)
    }

    /// A term that a cancel ended on `day` runs to `end` again. Other terms do not change.
    private static func extend(_ term: SubscriptionTerms, from day: FinancialDate, to end: FinancialDate) throws
        -> SubscriptionTerms
    {
        guard term.metadata.state.hasFinancialEffect, term.effective.end == day, end > day else { return term }
        return try .init(
            id: term.id, metadata: term.metadata, subscription: term.subscription,
            effective: .init(start: term.effective.start, end: end), currency: term.currency, charge: term.charge)
    }
    private static func extend(_ item: AnchoredRecurrenceTerms, from day: FinancialDate, to end: FinancialDate) throws
        -> AnchoredRecurrenceTerms
    {
        let term = item.terms
        guard term.metadata.state.hasFinancialEffect, term.effective.end == day, end > day else { return item }
        return .init(
            terms: try .init(
                id: term.id, metadata: term.metadata, effective: .init(start: term.effective.start, end: end),
                settings: term.settings, pauses: term.pauses),
            anchor: item.anchor)
    }
}
