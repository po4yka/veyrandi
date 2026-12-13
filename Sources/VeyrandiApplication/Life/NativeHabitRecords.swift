public import Foundation
public import VeyrandiCore

public enum NativeHabitOutcome: Hashable, Sendable {
    case avoided(estimate: Money?)
    case consumed(actual: EntityID<LedgerEvent>?)
}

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

public struct NativeHabit: Hashable, Sendable, Identifiable {
    public let id: EntityID<HabitRule>
    public let recurrence: EntityID<RecurrenceRule>
    public let recurrenceTerms: EntityID<RecurrenceTerms>
    public var name: String
    public var schedule: RecurrenceSchedule
    public var starts: FinancialDate
    public var ends: FinancialDate?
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
        public let avoidedCost: Money?
        public let slotsWithoutEstimate: Int
        public let unlinkedConsumed: Int
        public let slots: [FinancialDate]
        public let avoidedParts: [NativeLifeTimePart]?
    }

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
            slots: value.slots.filter { $0 <= cutoff }.reversed(),
            avoidedParts: missing > 0
                ? nil
                : value.avoidedAmounts.map {
                    .init(
                        kind: .expense, amount: ExactRational($0.amount.amount), currency: $0.amount.currency,
                        date: $0.slot)
                })
    }

    public static func actualSources(
        for habit: NativeHabit, slot: FinancialDate, in book: LedgerBook, today: FinancialDate
    ) -> [NativeSourceRecords.Source] {
        let taken = Set(
            habit.occurrences.compactMap { occurrence -> EntityID<LedgerEvent>? in
                guard occurrence.slot != slot, case .consumed(let actual?) = occurrence.outcome else { return nil }
                return actual
            })
        return NativeSourceRecords.sources(in: book, currency: habit.currency, purpose: .expense, today: today)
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
        try NativeRecordChecks.name(habit.name)
        try habit.schedule.validate()
        guard habit.ends.map({ $0 >= habit.starts }) ?? true else {
            throw DomainValidationError.outOfRange("habit dates")
        }
        for pause in habit.pauses where pause.start < habit.starts || habit.ends.map({ pause.end > $0 }) ?? false {
            throw DomainValidationError.outOfRange("habit pause")
        }
        if let baseline = habit.baseline {
            try baseline.require(currency: habit.currency)
            try NativeRecordChecks.notNegative(baseline)
        }
        try NativeRecordChecks.unique(habit.occurrences.map(\.id))
        try NativeRecordChecks.unique(habit.occurrences.map(\.slot))
        var actuals: [EntityID<LedgerEvent>] = []
        for occurrence in habit.occurrences {
            switch occurrence.outcome {
            case .avoided(let estimate?):
                try estimate.require(currency: habit.currency)
                try NativeRecordChecks.notNegative(estimate)
            case .consumed(let actual?): actuals.append(actual)
            case .avoided(nil), .consumed(nil): break
            }
        }
        try NativeRecordChecks.unique(actuals)
    }
}
