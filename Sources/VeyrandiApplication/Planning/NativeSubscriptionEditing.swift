public import Foundation
public import VeyrandiCore

public enum NativeSubscriptionLifecycle: Hashable, Sendable {
    case pause(FinancialDateRange)
    case resume(FinancialDate)
    case end(FinancialDate)
    case archive
    case restore
    case cancel(FinancialDate)
    case keep
    case delete
}

public struct NativeSubscriptionDatedChange: Hashable, Sendable {
    public let name: String
    public let currency: Currency
    public let charge: EstimateRange
    public let settings: RecurrenceSettings
    public let anchor: FinancialDate
    public let dates: FinancialDateRange
    public let priceID: EntityID<SubscriptionTerms>
    public let recurrenceID: EntityID<RecurrenceTerms>
    public init(
        name: String, currency: Currency, charge: EstimateRange, settings: RecurrenceSettings, anchor: FinancialDate,
        dates: FinancialDateRange, priceID: EntityID<SubscriptionTerms>, recurrenceID: EntityID<RecurrenceTerms>
    ) {
        self.name = name; self.currency = currency; self.charge = charge; self.settings = settings; self.anchor = anchor
        self.dates = dates; self.priceID = priceID; self.recurrenceID = recurrenceID
    }
}

public enum NativeSubscriptionApplyFrom: String, Hashable, Sendable, CaseIterable { case nextCharge, today, date }

public enum NativeSubscriptionEditing {
    public static func editStart(_ original: SubscriptionPlan, today: FinancialDate) -> FinancialDate {
        guard let anchor = original.recurrences.last(where: { $0.terms.metadata.state.isActive })?.anchor else {
            return today
        }
        return max(today, anchor)
    }

    public static func datedChange(
        _ original: SubscriptionPlan, change: NativeSubscriptionDatedChange,
        at instant: Date
    ) throws -> SubscriptionPlan {
        let from = change.dates.start; let end = change.dates.end
        let priceID = change.priceID; let recurrenceID = change.recurrenceID
        guard original.subscription.metadata.state.isActive,
            original.horizon.contains(from), end >= from, end <= original.horizon.end,
            !original.terms.contains(where: { $0.id == priceID }),
            !original.recurrences.contains(where: { $0.terms.id == recurrenceID })
        else { throw DomainValidationError.conflict }
        let owner = original.subscription
        let metadata = try RecordMetadata(spaceID: owner.metadata.spaceID, createdAt: instant)
        let reference = ScopedReference<Subscription>(spaceID: owner.metadata.spaceID, id: owner.id)
        func through(_ start: FinancialDate) throws -> FinancialDate? {
            start < from ? try from.adding(days: -1) : (start > from ? end : nil)
        }
        func last(_ starts: [FinancialDate]) throws -> FinancialDate {
            try starts.filter { $0 > from && $0 <= end }.min().map { try $0.adding(days: -1) } ?? end
        }
        let priceEnd = try last(
            original.terms.filter(\.metadata.state.hasFinancialEffect).map(\.effective.start))
        var terms = try original.terms.map { try trim($0, through: through($0.effective.start), at: instant) }
        terms.append(
            try .init(
                id: priceID, metadata: metadata, subscription: reference,
                effective: .init(start: from, end: priceEnd), currency: change.currency, charge: change.charge))
        let effective = original.recurrences.map(\.terms).filter(\.metadata.state.hasFinancialEffect)
        let dates = try FinancialDateRange(start: from, end: last(effective.map(\.effective.start)))
        var recurrences = try original.recurrences.map { item in
            try trim(item, through: through(item.terms.effective.start), at: instant)
        }
        let pauses = try merged(effective.flatMap(\.pauses).compactMap { intersection($0, dates) })
        recurrences.append(
            .init(
                terms: try .init(
                    id: recurrenceID, metadata: metadata, effective: dates, settings: change.settings,
                    pauses: pauses), anchor: change.anchor))
        let subscription = try Subscription(
            id: owner.id, metadata: owner.metadata, name: change.name,
            recurrence: owner.recurrence, counterparty: owner.counterparty, profile: owner.profile)
        let rule = try RecurrenceRule(
            id: original.rule.id, metadata: original.rule.metadata, name: change.name,
            terms: recurrences.map { .init(spaceID: owner.metadata.spaceID, id: $0.terms.id) })
        return try .init(
            subscription: subscription, rule: rule, recurrences: recurrences,
            terms: terms, access: original.access, reportingCurrency: original.reportingCurrency,
            horizon: original.horizon, actualLinks: original.actualLinks)
    }
    // swiftlint:disable:next cyclomatic_complexity
    public static func lifecycle(
        _ original: SubscriptionPlan, action: NativeSubscriptionLifecycle,
        at instant: Date
    ) throws -> SubscriptionPlan {
        let owner = original.subscription
        var state = owner.metadata.state
        var recurrences = original.recurrences
        var terms = original.terms
        switch action {
        case .archive:
            guard state.isActive else { throw DomainValidationError.conflict }
            state = .archived
        case .restore:
            guard state == .archived else { throw DomainValidationError.conflict }
            state = .active
        case .pause(let range):
            guard state.isActive else { throw DomainValidationError.conflict }
            recurrences = try pause(original, range: range)
        case .resume(let from):
            guard state.isActive else { throw DomainValidationError.conflict }
            recurrences = try resume(original, from: from)
        case .end(let through):
            guard state.isActive, original.horizon.contains(through) else { throw DomainValidationError.conflict }
            terms = try terms.map { try trim($0, through: through, at: instant) }
            recurrences = try recurrences.map { try trim($0, through: through, at: instant) }
        default:
            return try cancellation(original, action: action, at: instant)
        }
        let metadata = try RecordMetadata(
            spaceID: owner.metadata.spaceID, revision: owner.metadata.revision,
            createdAt: owner.metadata.createdAt, updatedAt: instant, state: state)
        let subscription = try Subscription(
            id: owner.id, metadata: metadata, name: owner.name,
            recurrence: owner.recurrence, counterparty: owner.counterparty, profile: owner.profile)
        return try .init(
            subscription: subscription, rule: original.rule, recurrences: recurrences,
            terms: terms, access: original.access, reportingCurrency: original.reportingCurrency,
            horizon: original.horizon, actualLinks: original.actualLinks)
    }

    private static func pause(

        _ original: SubscriptionPlan, range: FinancialDateRange

    ) throws -> [AnchoredRecurrenceTerms] {
        guard original.horizon.contains(range.start), original.horizon.contains(range.end) else {
            throw DomainValidationError.conflict
        }
        return try original.recurrences.map { item in
            guard item.terms.metadata.state.isActive, let overlap = intersection(item.terms.effective, range) else {
                return item
            }
            return try replacing(item, pauses: merged(item.terms.pauses + [overlap]))
        }
    }
    private static func resume(_ original: SubscriptionPlan, from: FinancialDate) throws -> [AnchoredRecurrenceTerms] {
        guard original.horizon.contains(from) else { throw DomainValidationError.conflict }
        return try original.recurrences.map { item in
            let pauses = try item.terms.pauses.compactMap { pause -> FinancialDateRange? in
                if pause.end < from { return pause }
                if pause.start >= from { return nil }
                return try .init(start: pause.start, end: from.adding(days: -1))
            }
            return try replacing(item, pauses: pauses)
        }
    }
    private static func metadata(_ old: RecordMetadata, removedAt instant: Date) throws -> RecordMetadata {
        try .init(
            spaceID: old.spaceID, revision: old.revision, createdAt: old.createdAt,
            updatedAt: instant, state: .trashed(removedAt: instant))
    }
    private static func merged(_ pauses: [FinancialDateRange]) throws -> [FinancialDateRange] {
        var result: [FinancialDateRange] = []
        for pause in pauses.sorted(by: { $0.start < $1.start }) {
            if let last = result.last, try pause.start <= last.end.adding(days: 1) {
                result[result.count - 1] = try .init(start: last.start, end: max(last.end, pause.end))
            } else {
                result.append(pause)
            }
        }
        return result
    }
    private static func intersection(_ first: FinancialDateRange, _ second: FinancialDateRange) -> FinancialDateRange? {
        let start = max(first.start, second.start); let end = min(first.end, second.end)
        return FinancialDateRange(checkedStart: start, end: end)
    }
    static func trim(
        _ term: SubscriptionTerms, through date: FinancialDate?, at instant: Date
    ) throws -> SubscriptionTerms {
        guard term.metadata.state.hasFinancialEffect else { return term }
        if let date, term.effective.end <= date { return term }
        let dates = try date.flatMap { date in
            date >= term.effective.start ? try FinancialDateRange(start: term.effective.start, end: date) : nil
        }
        let state = dates == nil ? try metadata(term.metadata, removedAt: instant) : term.metadata
        return try .init(
            id: term.id, metadata: state, subscription: term.subscription, effective: dates ?? term.effective,
            currency: term.currency, charge: term.charge)
    }
    static func trim(
        _ item: AnchoredRecurrenceTerms, through date: FinancialDate?, at instant: Date
    ) throws -> AnchoredRecurrenceTerms {
        let term = item.terms
        guard term.metadata.state.hasFinancialEffect else { return item }
        if let date, term.effective.end <= date { return item }
        let dates = try date.flatMap { date in
            date >= term.effective.start ? try FinancialDateRange(start: term.effective.start, end: date) : nil
        }
        let state = dates == nil ? try metadata(term.metadata, removedAt: instant) : term.metadata
        let pauses = term.pauses.compactMap { intersection($0, dates ?? term.effective) }
        return .init(
            terms: try .init(
                id: term.id, metadata: state, effective: dates ?? term.effective, settings: term.settings,
                pauses: pauses),
            anchor: item.anchor)
    }
    private static func replacing(
        _ item: AnchoredRecurrenceTerms, pauses: [FinancialDateRange]
    ) throws -> AnchoredRecurrenceTerms {
        .init(
            terms: try .init(
                id: item.terms.id, metadata: item.terms.metadata,
                effective: item.terms.effective, settings: item.terms.settings, pauses: pauses), anchor: item.anchor)
    }
}

extension NativeSubscriptionEditing {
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
