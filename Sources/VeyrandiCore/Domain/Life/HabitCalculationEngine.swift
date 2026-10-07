extension LifeCalculationEngine {
    public static func habit(
        _ read: HabitCalculationRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<HabitSummary> {
        try read.source.context.requireCurrent(currentReadBasis)
        try read.rule.metadata.require(spaceID: read.source.context.basis.spaceID)
        try read.schedule.rule.metadata.require(spaceID: read.source.context.basis.spaceID)
        guard read.rule.metadata.state.hasFinancialEffect, read.schedule.rule.metadata.state.hasFinancialEffect,
            read.schedule.rule.id == read.rule.recurrence.id
        else {
            throw DomainValidationError.missingReference("effective habit recurrence")
        }
        try PlanningValidation.unique(read.history.occurrences.map(\.id))
        try ObligationCalendar.validateExpansion(
            rule: read.schedule.rule, terms: read.schedule.terms,
            existing: [], overrides: [], limit: 10000)
        let slots = try HabitCalculationState.slots(read)
        var state = HabitCalculationState(read: read)
        try state.validateOccurrences(slots: Set(slots))
        for slot in slots { try state.include(slot) }
        return try state.result(slots: slots)
    }
}

struct HabitCalculationState {
    let read: HabitCalculationRead
    var avoided = 0
    var consumed = 0
    var unknown = 0
    var upcoming = 0
    var longest = 0
    var streak = 0
    var savings: ExactRational = .zero
    var gaps: [String] = []
    /// Outcome of the effective occurrence of each slot, built once.
    private let outcomes: [FinancialDate: HabitOutcome]

    init(read: HabitCalculationRead) {
        self.read = read
        outcomes = Dictionary(
            read.history.occurrences.filter { $0.metadata.state.hasFinancialEffect }.map { ($0.slot, $0.outcome) },
            uniquingKeysWith: { first, _ in first })
    }

    static func slots(_ read: HabitCalculationRead) throws -> [FinancialDate] {
        var dates: [FinancialDate] = []
        for term in read.schedule.terms where term.terms.metadata.state.hasFinancialEffect {
            let expanded = try ObligationCalendar.calendarDates(entry: term, window: read.history.period, limit: 10000)
            dates += expanded.filter { day in !term.terms.pauses.contains { $0.contains(day) } }
        }
        try PlanningValidation.unique(dates)
        guard dates.count <= 10000 else { throw DomainValidationError.outOfRange("habit slots") }
        return dates.sorted()
    }

    func validateOccurrences(slots: Set<FinancialDate>) throws {
        let occurrences = read.history.occurrences
        try PlanningValidation.unique(occurrences.filter { $0.metadata.state.hasFinancialEffect }.map(\.slot))
        var actuals: Set<ScopedReference<LedgerEvent>> = []
        let events = Dictionary(
            read.source.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first })
        for occurrence in occurrences {
            try occurrence.metadata.require(spaceID: read.source.context.basis.spaceID)
            guard occurrence.metadata.state.hasFinancialEffect else { continue }
            guard occurrence.rule.id == read.rule.id else {
                throw DomainValidationError.missingReference("habit nominal slot")
            }
            guard read.history.period.contains(occurrence.slot) else { continue }
            guard slots.contains(occurrence.slot) else {
                throw DomainValidationError.missingReference("habit nominal slot")
            }
            if case .consumed(let actual) = occurrence.outcome, let actual {
                guard actuals.insert(actual).inserted, let event = events[actual.id],
                    event.dates.financialDate <= read.source.context.cutoff, try Self.hasExpense(event)
                else { throw DomainValidationError.invalidValue("habit actual coverage") }
            }
        }
    }

    /// A consumed habit spends money, so its actual needs an effective expense or fee component.
    private static func hasExpense(_ event: LedgerEvent) throws -> Bool {
        try event.components.contains {
            try $0.metadata.state.hasFinancialEffect
                && ReportFlow.kind(component: $0, movements: event.movements).expense
        }
    }

    mutating func include(_ slot: FinancialDate) throws {
        guard slot <= read.source.context.cutoff else {
            upcoming += 1; return
        }
        let outcome = outcomes[slot] ?? .unknown
        switch outcome {
        case .unknown: unknown += 1; streak = 0; gaps.append("habit-unrecorded-outcome")
        case .consumed(let actual):
            consumed += 1; streak = 0
            if actual == nil { gaps.append("habit-unlinked-consumption") }
        case .avoided(let estimate):
            avoided += 1; streak += 1; longest = max(longest, streak)
            guard let amount = estimate ?? read.rule.baselineCost else {
                gaps.append("habit-unknown-estimate"); return
            }
            guard let value = try read.source.context.converted(amount) else {
                gaps.append("habit-rate:\(amount.currency.code)"); return
            }
            savings = try savings.adding(value.value)
        }
    }

    func result(slots: [FinancialDate]) throws -> FinancialCalculationResult<HabitSummary> {
        let space = read.source.context.basis.spaceID
        let records =
            try [
                FinancialInputCapture.record(.init(spaceID: space, id: read.rule.id), metadata: read.rule.metadata),
                FinancialInputCapture.record(
                    .init(spaceID: space, id: read.schedule.rule.id), metadata: read.schedule.rule.metadata),
            ]
            + read.schedule.terms.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.terms.id), metadata: $0.terms.metadata)
            }
            + read.history.occurrences.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
        return try .init(
            context: read.source.context.capturing(records), formula: "habit-estimate",
            value: .init(
                read: read,
                estimatedAvoidedCost: .init(value: savings, unit: .money(read.source.context.reportingCurrency)),
                avoided: avoided, consumed: consumed, unknown: unknown, upcoming: upcoming,
                longestAvoidedStreak: longest,
                currentAvoidedStreak: streak, slots: slots), gaps: gaps)
    }
}
