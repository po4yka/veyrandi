import Testing
import VeyrandiCore

/// A daily synthetic habit that starts on the shared fixture day and runs for `days` days.
struct HabitReviewFixture {
    let base: FinancialEngineFixture
    let terms: RecurrenceTerms
    let recurrence: RecurrenceRule
    let rule: HabitRule
    let days: Int
    var space: SpaceID { base.metadata.spaceID }
    var ruleReference: ScopedReference<HabitRule> { .init(spaceID: space, id: rule.id) }

    init(days: Int = 5, pauses: [FinancialDateRange] = [], baseline: Money? = nil) throws {
        base = try FinancialEngineFixture()
        self.days = days
        terms = try RecurrenceTerms(
            metadata: base.metadata,
            effective: .init(start: base.day, end: base.day.adding(days: days - 1)),
            settings: .init(schedule: .daily(every: 1), clock: .init(timeZoneIdentifier: "UTC")),
            pauses: pauses)
        recurrence = try RecurrenceRule(
            metadata: base.metadata, name: "Daily", terms: [.init(spaceID: base.metadata.spaceID, id: terms.id)])
        rule = try HabitRule(
            metadata: base.metadata, name: "Synthetic habit",
            recurrence: .init(spaceID: base.metadata.spaceID, id: recurrence.id), baselineCost: baseline)
    }

    func day(_ offset: Int) throws -> FinancialDate { try base.day.adding(days: offset) }

    func removed(space: SpaceID? = nil) throws -> RecordMetadata {
        try RecordMetadata(
            spaceID: space ?? self.space, createdAt: base.metadata.createdAt,
            state: .trashed(removedAt: base.metadata.createdAt))
    }

    func occurrence(
        _ offset: Int, _ outcome: HabitOutcome, metadata: RecordMetadata? = nil,
        rule override: ScopedReference<HabitRule>? = nil
    ) throws -> HabitOccurrence {
        try HabitOccurrence(
            metadata: metadata ?? base.metadata, rule: override ?? ruleReference, slot: day(offset),
            outcome: outcome)
    }

    /// `cutoff` and `periodDays` are day offsets from the first slot; the period starts on the first slot.
    func read(
        cutoff: Int? = nil, periodDays: Int? = nil, occurrences: [HabitOccurrence], events: [LedgerEvent] = [],
        rule habit: HabitRule? = nil
    ) throws -> HabitCalculationRead {
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: day(cutoff ?? days - 1), reportingCurrency: .usd)
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account], units: [base.unit], openings: [base.opening], events: events)
        return HabitCalculationRead(
            source: try .init(context: context, ledger: ledger), rule: habit ?? rule,
            schedule: .init(rule: recurrence, terms: [.init(terms: terms, anchor: base.day)]),
            history: .init(
                period: try .init(start: base.day, end: day((periodDays ?? days) - 1)), occurrences: occurrences))
    }

    func calculate(_ read: HabitCalculationRead) throws -> FinancialCalculationResult<HabitSummary> {
        try LifeCalculationEngine.habit(read, currentReadBasis: base.basis)
    }

    func event(_ purpose: ComponentPurpose, amount: String = "5") throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
        let positive = [.income, .refund].contains(purpose)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: space, id: component.id), unit: base.unit,
            amount: positive ? money : money.negated())
        return try .init(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(components: [component], movements: [movement]))
    }

    func consumed(_ offset: Int, by event: LedgerEvent) throws -> HabitOccurrence {
        try occurrence(offset, .consumed(actual: .init(spaceID: space, id: event.id)))
    }
}
