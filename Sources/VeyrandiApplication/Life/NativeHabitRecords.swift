public import Foundation
public import VeyrandiCore

/// What the person states for a slot. A slot without a statement is unknown.
public enum NativeHabitOutcome: Hashable, Sendable {
    /// A stated estimate keeps its own basis. Nil uses the current baseline of the habit.
    case avoided(estimate: Money?)
    /// The optional confirmed expense of the slot.
    case consumed(actual: EntityID<LedgerEvent>?)
}

/// The stated result of one nominal slot.
public struct NativeHabitOccurrence: Hashable, Sendable, Identifiable {
    public let id: EntityID<HabitOccurrence>
    public var slot: FinancialDate
    public var outcome: NativeHabitOutcome

    public init(id: EntityID<HabitOccurrence> = .init(), slot: FinancialDate, outcome: NativeHabitOutcome) {
        self.id = id
        self.slot = slot
        self.outcome = outcome
    }
}

/// A habit: a nominal schedule, an optional baseline cost, pauses, and stated results. An avoided cost is an estimate;
/// it creates no income and no goal funding.
public struct NativeHabit: Hashable, Sendable, Identifiable {
    public let id: EntityID<HabitRule>
    public let recurrence: EntityID<RecurrenceRule>
    public let recurrenceTerms: EntityID<RecurrenceTerms>
    public var name: String
    public var schedule: RecurrenceSchedule
    public var starts: FinancialDate
    public var ends: FinancialDate?
    /// The currency of the baseline and of each stated estimate.
    public var currency: Currency
    public var baseline: Money?
    public var pauses: [FinancialDateRange]
    public var occurrences: [NativeHabitOccurrence]
    public var archived: Bool
    public let createdAt: Date

    public init(
        id: EntityID<HabitRule> = .init(), recurrence: EntityID<RecurrenceRule> = .init(),
        recurrenceTerms: EntityID<RecurrenceTerms> = .init(), name: String, schedule: RecurrenceSchedule,
        starts: FinancialDate, ends: FinancialDate? = nil, currency: Currency, baseline: Money? = nil,
        pauses: [FinancialDateRange] = [], occurrences: [NativeHabitOccurrence] = [], archived: Bool = false,
        createdAt: Date
    ) {
        self.id = id
        self.recurrence = recurrence
        self.recurrenceTerms = recurrenceTerms
        self.name = name
        self.schedule = schedule
        self.starts = starts
        self.ends = ends
        self.currency = currency
        self.baseline = baseline
        self.pauses = pauses
        self.occurrences = occurrences
        self.archived = archived
        self.createdAt = createdAt
    }

    /// Nil means unknown.
    public func outcome(on slot: FinancialDate) -> NativeHabitOutcome? {
        occurrences.first { $0.slot == slot }?.outcome
    }
}

public enum NativeHabitRecords {
    public struct Summary: Hashable, Sendable {
        public let avoided: Int
        public let consumed: Int
        public let unknown: Int
        public let currentStreak: Int
        public let longestStreak: Int
        /// Nil when an avoided slot has no estimate, so a saving cannot be claimed.
        public let avoidedCost: Money?
        /// Avoided slots with neither a stated estimate nor a baseline.
        public let slotsWithoutEstimate: Int
        /// Consumed slots with no linked expense.
        public let unlinkedConsumed: Int
        /// The slots from the start through the cutoff, latest first. A paused slot is not listed.
        public let slots: [FinancialDate]
    }

    /// The streak and the avoided-cost estimate from Core. A stated result on a slot that the current schedule no
    /// longer has is retained and does not count; a link to a record that has no effect now counts as not linked.
    public static func summary(
        _ habit: NativeHabit, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> Summary {
        let source = try FinancialLedgerRead(
            context: .init(basis: read.basis, cutoff: cutoff, reportingCurrency: habit.currency), ledger: read.ledger)
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: habit.createdAt)
        let (rule, schedule, period) = try core(habit, metadata: metadata, cutoff: cutoff)
        let slots =
            try LifeCalculationEngine.habit(
                .init(source: source, rule: rule, schedule: schedule, history: .init(period: period, occurrences: [])),
                currentReadBasis: read.basis
            ).value?.slots ?? []
        let open = Set(slots)
        let occurrences = try habit.occurrences.filter { open.contains($0.slot) }.map { occurrence in
            try HabitOccurrence(
                id: occurrence.id, metadata: metadata, rule: .init(spaceID: read.basis.spaceID, id: habit.id),
                slot: occurrence.slot,
                outcome: core(occurrence.outcome, space: read.basis.spaceID, ledger: read.ledger, cutoff: cutoff))
        }
        let result = try LifeCalculationEngine.habit(
            .init(
                source: source, rule: rule, schedule: schedule,
                history: .init(period: period, occurrences: occurrences)),
            currentReadBasis: read.basis)
        guard let value = result.value else { throw DomainValidationError.invalidValue("habit summary") }
        let missing = result.gaps.filter { $0 == "habit-unknown-estimate" }.count
        return try .init(
            avoided: value.avoided, consumed: value.consumed, unknown: value.unknown,
            currentStreak: value.currentAvoidedStreak, longestStreak: value.longestAvoidedStreak,
            avoidedCost: missing > 0
                ? nil
                : MoneyCalculations.quantize(
                    value.estimatedAvoidedCost, using: .init(scale: habit.currency.minorUnits)
                ).money,
            slotsWithoutEstimate: missing,
            unlinkedConsumed: result.gaps.filter { $0 == "habit-unlinked-consumption" }.count,
            slots: value.slots.filter { $0 <= cutoff }.reversed())
    }

    /// Effective expenses up to `today` that no other result of the habit names, latest first.
    public static func actualSources(
        for habit: NativeHabit, slot: FinancialDate, in book: LedgerBook, today: FinancialDate
    ) -> [NativeBusinessRecords.Source] {
        let taken = Set(
            habit.occurrences.compactMap { occurrence -> EntityID<LedgerEvent>? in
                guard occurrence.slot != slot, case .consumed(let actual?) = occurrence.outcome else { return nil }
                return actual
            })
        return NativeBusinessRecords.sources(in: book, currency: habit.currency, purpose: .expense, today: today)
            .filter { !taken.contains($0.event.id) }
    }

    private static func core(
        _ habit: NativeHabit, metadata: RecordMetadata, cutoff: FinancialDate
    ) throws -> (HabitRule, HabitSchedule, FinancialDateRange) {
        let space = metadata.spaceID
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        let terms = try RecurrenceTerms(
            id: habit.recurrenceTerms, metadata: metadata,
            effective: .init(start: habit.starts, end: habit.ends ?? last),
            settings: .init(schedule: habit.schedule, clock: .init(timeZoneIdentifier: "UTC")), pauses: habit.pauses)
        let recurrence = try RecurrenceRule(
            id: habit.recurrence, metadata: metadata, name: habit.name, terms: [.init(spaceID: space, id: terms.id)])
        let rule = try HabitRule(
            id: habit.id, metadata: metadata, name: habit.name, recurrence: .init(spaceID: space, id: recurrence.id),
            baselineCost: habit.baseline)
        let end = max(habit.starts, min(habit.ends ?? cutoff, cutoff))
        return (
            rule, .init(rule: recurrence, terms: [.init(terms: terms, anchor: habit.starts)]),
            try .init(start: habit.starts, end: end)
        )
    }

    private static func core(
        _ outcome: NativeHabitOutcome, space: SpaceID, ledger: LedgerBook, cutoff: FinancialDate
    ) -> HabitOutcome {
        switch outcome {
        case .avoided(let estimate): return .avoided(estimatedCost: estimate)
        case .consumed(nil): return .consumed(actual: nil)
        case .consumed(let actual?):
            let event = ledger.events.first { $0.id == actual && $0.metadata.state.isActive }
            let effective = event.map { event in
                event.dates.financialDate <= cutoff
                    && event.components.contains {
                        $0.metadata.state.isActive && [.expense, .fee].contains($0.purpose)
                    }
            }
            return .consumed(actual: effective == true ? .init(spaceID: space, id: actual) : nil)
        }
    }
}

extension NativeLifeBook {
    /// States or corrects the result of a slot. Nil clears the statement, so the slot is unknown again.
    public mutating func setOutcome(
        _ outcome: NativeHabitOutcome?, slot: FinancialDate, habitID: EntityID<HabitRule>
    ) throws {
        guard let index = habits.firstIndex(where: { $0.id == habitID }) else {
            throw DomainValidationError.missingReference("habit")
        }
        guard let outcome else {
            habits[index].occurrences.removeAll { $0.slot == slot }
            return
        }
        if let existing = habits[index].occurrences.firstIndex(where: { $0.slot == slot }) {
            habits[index].occurrences[existing].outcome = outcome
        } else {
            habits[index].occurrences.append(.init(slot: slot, outcome: outcome))
        }
    }
}

extension NativeLifeRules {
    static func validate(_ habit: NativeHabit) throws {
        try name(habit.name)
        try habit.schedule.validate()
        guard habit.ends.map({ $0 >= habit.starts }) ?? true else {
            throw DomainValidationError.outOfRange("habit dates")
        }
        for pause in habit.pauses where pause.start < habit.starts || habit.ends.map({ pause.end > $0 }) ?? false {
            throw DomainValidationError.outOfRange("habit pause")
        }
        if let baseline = habit.baseline {
            try baseline.require(currency: habit.currency)
            try notNegative(baseline)
        }
        try unique(habit.occurrences.map(\.id))
        try unique(habit.occurrences.map(\.slot))
        var actuals: [EntityID<LedgerEvent>] = []
        for occurrence in habit.occurrences {
            switch occurrence.outcome {
            case .avoided(let estimate?):
                try estimate.require(currency: habit.currency)
                try notNegative(estimate)
            case .consumed(let actual?): actuals.append(actual)
            case .avoided(nil), .consumed(nil): break
            }
        }
        try unique(actuals)
    }
}
