import Foundation

/// A repeating payment that is not a subscription, such as rent or groceries. The rule holds the schedule. Each terms
/// record holds the amount and the account for its part of the schedule.
public struct RepeatingPayment: DomainEntity, Hashable, Sendable {
    public static let stableTag = "RepeatingPayment"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let rule: ScopedReference<RecurrenceRule>
    /// The last allowed day when the user ended the payment. The terms keep a far end date otherwise.
    public let lastDay: FinancialDate?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, rule: ScopedReference<RecurrenceRule>,
        lastDay: FinancialDate? = nil
    ) throws {
        try rule.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.rule = rule
        self.lastDay = lastDay
    }
}

public struct RepeatingPaymentTerms: Hashable, Sendable {
    public let recurrence: AnchoredRecurrenceTerms
    public let amount: Money
    public let isEstimate: Bool
    public let account: ScopedReference<AccountUnit>
    public let category: ScopedReference<Category>?
    public let note: String?

    public init(
        recurrence: AnchoredRecurrenceTerms, amount: Money, isEstimate: Bool, account: ScopedReference<AccountUnit>,
        category: ScopedReference<Category>?, note: String?
    ) throws {
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        let space = recurrence.terms.metadata.spaceID
        try account.require(spaceID: space)
        try category?.require(spaceID: space)
        self.recurrence = recurrence
        self.amount = amount
        self.isEstimate = isEstimate
        self.account = account
        self.category = category
        self.note = note
    }
}

/// One accepted owner with its overrides and payment records. An occurrence exists only for a slot with a payment.
/// A skip or a new due date is an override, so the slot of the rule never moves.
public struct RepeatingPaymentPlan: Hashable, Sendable {
    public let payment: RepeatingPayment
    public let rule: RecurrenceRule
    public let terms: [RepeatingPaymentTerms]
    public let overrides: [CalendarOverride]
    public let occurrences: [Occurrence]
    public let obligations: [Obligation]
    public let coverage: [PaidCoverage]

    public init(
        payment: RepeatingPayment, rule: RecurrenceRule, terms: [RepeatingPaymentTerms],
        overrides: [CalendarOverride] = [], occurrences: [Occurrence] = [], obligations: [Obligation] = [],
        coverage: [PaidCoverage] = []
    ) throws {
        let space = payment.metadata.spaceID
        try rule.metadata.require(spaceID: space)
        guard payment.rule.id == rule.id, !terms.isEmpty else {
            throw DomainValidationError.invalidValue("repeating payment rule")
        }
        try ObligationCalendar.validateExpansion(
            rule: rule, terms: terms.map(\.recurrence), existing: occurrences, overrides: overrides, limit: 10000)
        try Self.requireOverrideCurrencies(overrides, terms: terms)
        try Self.requireRecords(obligations: obligations, coverage: coverage, occurrences: occurrences, space: space)
        self.payment = payment
        self.rule = rule
        self.terms = terms
        self.overrides = overrides
        self.occurrences = occurrences
        self.obligations = obligations
        self.coverage = coverage
    }

    private static func requireOverrideCurrencies(
        _ overrides: [CalendarOverride], terms: [RepeatingPaymentTerms]
    ) throws {
        // An override amount replaces the amount of the terms of its slot, so it has their currency.
        for override in overrides {
            guard let amount = override.amount else { continue }
            let owners = terms.filter { $0.recurrence.terms.effective.contains(override.key.slot) }
            guard owners.isEmpty || owners.contains(where: { $0.amount.currency == amount.currency }) else {
                throw DomainValidationError.currencyMismatch
            }
        }
    }

    private static func requireRecords(
        obligations: [Obligation], coverage: [PaidCoverage], occurrences: [Occurrence], space: SpaceID
    ) throws {
        try PlanningValidation.unique(obligations.map(\.id))
        try PlanningValidation.unique(coverage.map(\.id))
        let obligationIDs = Set(obligations.map(\.id))
        for value in obligations {
            try value.metadata.require(spaceID: space)
            // A repeating payment is money that the person pays, and it owns its obligations. The stored record
            // holds neither field, so another direction or owner would not come back from the store.
            guard value.terms.direction == .payable, value.terms.owner == .independent else {
                throw DomainValidationError.invalidValue("repeating payment obligation")
            }
        }
        for value in coverage {
            try value.metadata.require(spaceID: space)
            guard obligationIDs.contains(value.obligation.id) else {
                throw DomainValidationError.missingReference("repeating payment coverage")
            }
        }
        for occurrence in occurrences {
            switch occurrence.outcome {
            case .obligation(let reference):
                guard obligationIDs.contains(reference.id) else {
                    throw DomainValidationError.missingReference("repeating payment obligation")
                }
            case .actual: break
            default: throw DomainValidationError.invalidValue("repeating payment outcome")
            }
        }
    }

    /// The terms that apply last. Terms that start after the last day make no payment.
    public var currentTerms: RepeatingPaymentTerms? {
        let usable = terms(startingBy: payment.lastDay)
        return usable.max { $0.recurrence.terms.effective.start < $1.recurrence.terms.effective.start }
    }

    private func terms(startingBy last: FinancialDate?) -> [RepeatingPaymentTerms] {
        guard let last else { return terms }
        let usable = terms.filter { $0.recurrence.terms.effective.start <= last }
        return usable.isEmpty ? terms : usable
    }

    /// What each active link pays now. A trashed record pays nothing. A corrected record that is smaller than its
    /// links pays them in the order they were made, so one record never pays more than it holds. A link with
    /// nothing left has no entry.
    public static func paidCoverage(
        in plans: [RepeatingPaymentPlan], events: [LedgerEvent]
    ) throws -> [EntityID<PaidCoverage>: Money] {
        var left: [EntityID<EventComponent>: Money] = [:]
        for event in events where event.metadata.state.hasFinancialEffect {
            for component in event.components { left[component.id] = component.amount }
        }
        let links = plans.flatMap(\.coverage)
            .filter { $0.metadata.state.hasFinancialEffect }
            .sorted {
                $0.metadata.createdAt == $1.metadata.createdAt
                    ? $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
                    : $0.metadata.createdAt < $1.metadata.createdAt
            }
        var result: [EntityID<PaidCoverage>: Money] = [:]
        for link in links {
            guard let available = left[link.actualComponent.id], available.amount > .zero,
                available.currency == link.amounts.actualMoney.currency
            else { continue }
            let paid = available.amount < link.amounts.actualMoney.amount ? available : link.amounts.actualMoney
            left[link.actualComponent.id] = try available.subtracting(paid)
            result[link.id] = paid
        }
        return result
    }

    /// The records that an active occurrence saves or covers, with the amount that each one uses.
    /// An approved record is used in full, and a link on it comes on top. A trashed record uses nothing.
    public static func usedAmount(
        of component: EventComponent, event: LedgerEvent, in plans: [RepeatingPaymentPlan]
    ) throws -> Money {
        var used = Money(.zero, currency: component.amount.currency)
        guard event.metadata.state.hasFinancialEffect else { return used }
        for plan in plans {
            for occurrence in plan.occurrences where occurrence.metadata.state.hasFinancialEffect {
                if case .actual(let reference) = occurrence.outcome, reference.id == event.id {
                    used = try used.adding(component.amount)
                }
            }
            for value in plan.coverage
            where value.metadata.state.hasFinancialEffect && value.actualComponent.id == component.id
                && value.amounts.actualMoney.currency == used.currency
            {
                used = try used.adding(value.amounts.actualMoney)
            }
        }
        return used
    }
}

extension LedgerBook {
    func validateRepeatingPayments() throws {
        let owners = planning.repeatingPayments
        try PlanningValidation.unique(owners.map(\.payment.id))
        try PlanningValidation.unique(owners.map(\.rule.id))
        try PlanningValidation.unique(owners.flatMap { $0.terms.map(\.recurrence.terms.id) })
        try PlanningValidation.unique(owners.flatMap { $0.occurrences.map(\.id) })
        try PlanningValidation.unique(owners.flatMap { $0.obligations.map(\.id) })
        try PlanningValidation.unique(owners.flatMap { $0.coverage.map(\.id) })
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

extension LedgerCommandWorkingRead {
    mutating func updateRepeatingPayment(_ value: RepeatingPaymentPlan, at instant: Date) throws {
        let old = repeatingPayments.first { $0.payment.id == value.payment.id }
        if let old {
            // An approved entry owns no obligation and no link. The undo of its approval trashes the record in the
            // same command and can then take the entry out. An entry with a live record stays.
            let kept = old.occurrences.filter { entry in
                guard case .actual(let record) = entry.outcome else { return true }
                return events.contains { $0.id == record.id && $0.metadata.state.hasFinancialEffect }
            }
            guard value.rule.id == old.rule.id,
                Set(old.terms.map(\.recurrence.terms.id)).isSubset(of: Set(value.terms.map(\.recurrence.terms.id))),
                Set(kept.map(\.id)).isSubset(of: Set(value.occurrences.map(\.id))),
                Set(old.obligations.map(\.id)).isSubset(of: Set(value.obligations.map(\.id))),
                Set(old.coverage.map(\.id)).isSubset(of: Set(value.coverage.map(\.id)))
            else { throw DomainValidationError.invalidState("retained repeating payment identities") }
        }
        let accepted = try RepeatingPaymentPlan(
            payment: .init(
                id: value.payment.id,
                metadata: rebasedMetadata(value.payment.metadata, previous: old?.payment.metadata, at: instant),
                rule: value.payment.rule, lastDay: value.payment.lastDay),
            rule: .init(
                id: value.rule.id,
                metadata: rebasedMetadata(value.rule.metadata, previous: old?.rule.metadata, at: instant),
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
                    metadata: rebasedMetadata(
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
            id: value.id, metadata: rebasedMetadata(value.metadata, previous: previous?.metadata, at: instant),
            key: value.key, outcome: value.outcome)
    }

    private func rebased(_ value: Obligation, old: RepeatingPaymentPlan?, at instant: Date) throws -> Obligation {
        let previous = old?.obligations.first { $0.id == value.id }
        guard previous != value else { return value }
        return try .init(
            id: value.id, metadata: rebasedMetadata(value.metadata, previous: previous?.metadata, at: instant),
            terms: value.terms)
    }

    /// A retired link keeps its trashed state, so history shows what it paid.
    private func rebased(_ value: PaidCoverage, old: RepeatingPaymentPlan?, at instant: Date) throws -> PaidCoverage {
        let previous = old?.coverage.first { $0.id == value.id }
        guard previous != value else { return value }
        return try .init(
            id: value.id,
            metadata: rebasedMetadata(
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
            // An approved record is used in full, so it cannot also pay a link or a second occurrence.
            for component in event.components {
                let used = try RepeatingPaymentPlan.usedAmount(of: component, event: event, in: repeatingPayments)
                guard used.amount <= component.amount.amount else {
                    throw DomainValidationError.outOfRange("repeating payment record amount")
                }
            }
        }
    }

    /// Only a new or changed link or approved record is checked. A later correction of a record must stay possible,
    /// so a read limits a link to what the record holds at that time.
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
                component.purpose == .expense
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
        // An edit cannot lower a due amount below what its links already pay: the remaining amount would be negative.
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

    /// What the active links of `obligation` pay now, in its currency. A link that its record pays in part counts
    /// for the same part of its obligation amount, so a link in another currency stays in the obligation currency.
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
    /// The edit lowers the due amount of an obligation below the amount that its links pay.
    public static let repeatingPaymentDueBelowLinks = outOfRange("repeating payment due below its links")
}
