public import Foundation

/// The anchor keeps schedule phase when effective terms or the requested window change.
public struct AnchoredRecurrenceTerms: Hashable, Sendable {
    public let terms: RecurrenceTerms
    public let anchor: FinancialDate

    public init(terms: RecurrenceTerms, anchor: FinancialDate) {
        self.terms = terms
        self.anchor = anchor
    }
}

public enum CalendarClockAdjustment: String, Hashable, Sendable { case none, missingTime, repeatedTime }
public enum CalendarSlotState: Hashable, Sendable {
    case planned, paused, skipped
    case existing(OccurrenceOutcome)
}

public struct CalendarOverride: Hashable, Sendable {
    public let key: OccurrenceKey
    public let dueDate: FinancialDate?
    public let skipped: Bool
    public let amount: Money?

    public init(key: OccurrenceKey, dueDate: FinancialDate? = nil, skipped: Bool = false, amount: Money? = nil) {
        self.key = key
        self.dueDate = dueDate
        self.skipped = skipped
        self.amount = amount
    }
}

public struct CalendarSlot: Hashable, Sendable {
    public let key: OccurrenceKey
    public let dueDate: FinancialDate
    public let instant: Date?
    public let clockAdjustment: CalendarClockAdjustment
    public let state: CalendarSlotState
    public let amountOverride: Money?
}

public struct CalendarExpansionContext: Hashable, Sendable {
    public let existing: [Occurrence]
    public let overrides: [CalendarOverride]
    public let maximumSlots: Int

    public init(existing: [Occurrence] = [], overrides: [CalendarOverride] = [], maximumSlots: Int = 10000) {
        self.existing = existing
        self.overrides = overrides
        self.maximumSlots = maximumSlots
    }
}

public enum ObligationCalendar {
    /// Weekday numbers use ISO order: Monday is 1 and Sunday is 7.
    /// The window selects nominal slots. A postponed due date can fall outside it.
    public static func expand(
        rule: RecurrenceRule, terms: [AnchoredRecurrenceTerms], within window: FinancialDateRange,
        context: CalendarExpansionContext = .init()
    ) throws -> [CalendarSlot] {
        let existing = context.existing
        let overrides = context.overrides
        let maximumSlots = context.maximumSlots
        try validateExpansion(rule: rule, terms: terms, existing: existing, overrides: overrides, limit: maximumSlots)
        guard rule.metadata.state.hasFinancialEffect else { return [] }
        let recordedSlots = Dictionary(
            uniqueKeysWithValues: existing.filter { $0.metadata.state.hasFinancialEffect }.map { ($0.key.slot, $0) })
        let slotOverrides = Dictionary(uniqueKeysWithValues: overrides.map { ($0.key.slot, $0) })
        var result: [CalendarSlot] = []
        for entry in terms.sorted(by: { $0.terms.effective.start < $1.terms.effective.start }) {
            guard entry.terms.metadata.state.hasFinancialEffect else { continue }
            let clockResolver = try ClockResolver(entry.terms.settings.clock)
            for date in try calendarDates(entry: entry, window: window, limit: maximumSlots) {
                guard result.count < maximumSlots else { throw DomainValidationError.outOfRange("calendar slot limit") }
                let key = OccurrenceKey(
                    rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
                    terms: ScopedReference(spaceID: rule.metadata.spaceID, id: entry.terms.id), slot: date)
                let override = slotOverrides[date]
                let dueDate = override?.dueDate ?? date
                let recorded = recordedSlots[key.slot]
                let paused = entry.terms.pauses.contains { $0.contains(date) }
                let state = slotState(recorded: recorded, paused: paused, skipped: override?.skipped == true)
                // Only slots that `prepare` can accept need an instant.
                let clock =
                    try canPrepare(state, retryFailed: true) ? clockResolver.resolve(day: dueDate) : (nil, .none)
                result.append(
                    CalendarSlot(
                        key: key, dueDate: dueDate, instant: clock.0, clockAdjustment: clock.1, state: state,
                        amountOverride: override?.amount))
            }
        }
        result += try retainedSlots(
            existing: recordedSlots.values, generated: Set(result.map(\.key.slot)), within: window,
            used: result.count, limit: maximumSlots)
        return result.sorted {
            if $0.dueDate != $1.dueDate { return $0.dueDate < $1.dueDate }
            return $0.key.slot < $1.key.slot
        }
    }
    /// A processed occurrence whose slot no terms generate any more is a recorded fact and stays visible.
    /// Pending and failed occurrences hold no outcome, so they are dropped with their slot.
    static func retainedSlots(
        existing: Dictionary<FinancialDate, Occurrence>.Values, generated: Set<FinancialDate>,
        within window: FinancialDateRange, used: Int, limit: Int
    ) throws -> [CalendarSlot] {
        var count = used
        var retained: [CalendarSlot] = []
        for occurrence in existing.sorted(by: { $0.key.slot < $1.key.slot })
        where window.contains(occurrence.key.slot) && !generated.contains(occurrence.key.slot) {
            switch occurrence.outcome {
            case .pending, .failed: continue
            default: break
            }
            guard count < limit else { throw DomainValidationError.outOfRange("calendar slot limit") }
            count += 1
            retained.append(
                CalendarSlot(
                    key: occurrence.key, dueDate: occurrence.key.slot, instant: nil, clockAdjustment: .none,
                    state: .existing(occurrence.outcome), amountOverride: nil))
        }
        return retained
    }

    static func slotState(recorded: Occurrence?, paused: Bool, skipped: Bool) -> CalendarSlotState {
        if let recorded {
            switch recorded.outcome {
            case .pending, .failed: break
            default: return .existing(recorded.outcome)
            }
        }
        if paused { return .paused }
        if skipped { return .skipped }
        if let recorded { return .existing(recorded.outcome) }
        return .planned
    }

}
