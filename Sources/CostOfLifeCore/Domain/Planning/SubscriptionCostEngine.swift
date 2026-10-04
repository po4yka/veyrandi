public struct SubscriptionCostRecords: Hashable, Sendable {
    public var recurrenceTerms: [AnchoredRecurrenceTerms] = []
    public var terms: [SubscriptionTerms] = []
    public var access: [ServiceInterval] = []
    public var actualLinks: [SubscriptionActualLink] = []
    public var subscriptions: [Subscription] = []
    public var calendar: CalendarExpansionContext = .init()
    public init() {}
}
public struct SubscriptionCostInput: Hashable, Sendable {
    public let subscription: Subscription
    public let rule: RecurrenceRule
    public let period: FinancialDateRange
    public let ledger: LedgerBook
    public let records: SubscriptionCostRecords
    public init(
        subscription: Subscription, rule: RecurrenceRule, period: FinancialDateRange,
        ledger: LedgerBook, records: SubscriptionCostRecords
    ) {
        self.subscription = subscription
        self.rule = rule
        self.period = period
        self.ledger = ledger
        self.records = records
    }
}
public struct SubscriptionCostCalculation: Hashable, Sendable {
    public let actual: ExactQuantity
    public let scheduled: ExactEstimateRange
    public let normalizedMonthly: ExactEstimateRange
    public let activeDays: Int
    public let trialDays: Int
    public let scheduledDates: [FinancialDate]
}
public enum SubscriptionCostEngine {
    public static func evaluate(
        _ input: SubscriptionCostInput, context: FinancialCalculationContext,
        current: CalculationReadBasis
    ) throws -> FinancialCalculationResult<SubscriptionCostCalculation> {
        try context.requireCurrent(current)
        try validate(input, context: context)
        let context = try context.capturing(
            [
                PlanningEngineCapture.record(input.subscription.id, input.subscription.metadata),
                PlanningEngineCapture.record(input.rule.id, input.rule.metadata),
            ]
                + input.records.recurrenceTerms.map { PlanningEngineCapture.record($0.terms.id, $0.terms.metadata) }
                + input.records.terms.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.access.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.subscriptions.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + input.records.actualLinks.map { PlanningEngineCapture.record($0.id, $0.metadata) }
                + PlanningEngineCapture.ledger(input.ledger))
        guard input.subscription.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: context, formula: "subscription-cost-v1", value: nil,
                gaps: ["inactive subscription"])
        }
        var state = SubscriptionCostState(context: context)
        let slots = try ObligationCalendar.expand(
            rule: input.rule, terms: input.records.recurrenceTerms,
            within: input.period, context: input.records.calendar)
        for slot in slots {
            if slot.state == .paused || slot.state == .skipped { continue }
            if case .existing(.skipped) = slot.state { continue }
            guard
                let term = input.records.terms.first(where: {
                    $0.effective.contains(slot.dueDate) && $0.metadata.state.isActive
                })
            else {
                state.scheduled.append(ExactEstimateRange())
                state.gaps.append("subscription terms missing")
                continue
            }
            try state.schedule(slot, charge: term.charge)
        }
        try includeActuals(input, context: context, state: &state)
        let days = try accessDays(input.records.access, subscription: input.subscription, within: input.period)
        try state.normalize(input)
        return try FinancialCalculationResult(
            context: context, formula: "subscription-cost-v1",
            value: state.result(days: days), gaps: state.gaps)
    }
    static func validate(_ input: SubscriptionCostInput, context: FinancialCalculationContext) throws {
        try input.subscription.metadata.require(spaceID: context.basis.spaceID)
        guard input.rule.id == input.subscription.recurrence.id,
            input.ledger.spaceID == context.basis.spaceID, input.ledger.generation == context.basis.storeGeneration
        else {
            throw DomainValidationError.conflict
        }
        try PlanningValidation.unique(input.records.terms.map(\.id))
        let terms = input.records.terms.sorted { $0.effective.start < $1.effective.start }
        for term in terms {
            try term.metadata.require(spaceID: context.basis.spaceID)
            guard term.subscription.id == input.subscription.id else {
                throw DomainValidationError.missingReference("subscription terms")
            }
        }
        for pair in zip(terms, terms.dropFirst()) where pair.0.effective.end >= pair.1.effective.start {
            throw DomainValidationError.invalidValue("overlapping subscription terms")
        }
    }
    static func accessDays(
        _ intervals: [ServiceInterval], subscription: Subscription,
        within: FinancialDateRange
    ) throws -> (active: Int, trial: Int) {
        try PlanningValidation.unique(intervals.map(\.id))
        var active: Set<FinancialDate> = []
        var trial: Set<FinancialDate> = []
        guard within.start.days(to: within.end) < 36600 else {
            throw DomainValidationError.outOfRange("subscription horizon")
        }
        for interval in intervals where interval.metadata.state.hasFinancialEffect {
            try interval.metadata.require(spaceID: subscription.metadata.spaceID)
            guard interval.subscription.id == subscription.id else {
                throw DomainValidationError.missingReference("service subscription")
            }
            let start = max(within.start, interval.dates.start)
            let end = min(within.end, interval.dates.end)
            guard start <= end else { continue }
            for offset in 0...start.days(to: end) {
                let day = try start.adding(days: offset)
                if interval.kind == .trial { trial.insert(day) } else { active.insert(day) }
            }
        }
        return (active.subtracting(trial).count, trial.count)
    }
}
