import Foundation
import Testing
import VeyrandiCore

/// Subscription cost review fixes: captured inputs, slot dates, lifecycle states and normalization dates.
struct SubscriptionCostLifecycleTests {
    private struct Scenario {
        let finance: FinancialEngineFixture
        let space: SpaceID
        let terms: RecurrenceTerms
        let rule: RecurrenceRule
        let subscription: Subscription
        var prices: [SubscriptionTerms] = []
        var recurrenceTerms: [AnchoredRecurrenceTerms]
        var calendar = CalendarExpansionContext()
        var actualLinks: [SubscriptionActualLink] = []
        var ledger: LedgerBook
        let period: FinancialDateRange
        let cutoff: FinancialDate

        init(
            schedule: RecurrenceSchedule, termsEffective: FinancialDateRange, period: FinancialDateRange,
            cutoff: FinancialDate, ruleState: LifecycleState = .active
        ) throws {
            finance = try FinancialEngineFixture()
            space = finance.metadata.spaceID
            terms = try RecurrenceTerms(
                metadata: finance.metadata, effective: termsEffective,
                settings: .init(schedule: schedule, clock: .init(timeZoneIdentifier: "UTC")))
            rule = try RecurrenceRule(
                metadata: Self.metadata(finance, state: ruleState), name: "Rule",
                terms: [.init(spaceID: space, id: terms.id)])
            subscription = try Subscription(
                metadata: finance.metadata, name: "Service", recurrence: .init(spaceID: space, id: rule.id))
            recurrenceTerms = [.init(terms: terms)]
            ledger = finance.book
            self.period = period
            self.cutoff = cutoff
        }

        static func metadata(_ finance: FinancialEngineFixture, state: LifecycleState) throws -> RecordMetadata {
            try RecordMetadata(spaceID: finance.metadata.spaceID, createdAt: finance.metadata.createdAt, state: state)
        }

        mutating func addPrice(
            _ amount: String, from start: FinancialDate, to end: FinancialDate, state: LifecycleState = .active
        ) throws {
            let money = try Money(amount, currency: .usd)
            prices.append(
                try SubscriptionTerms(
                    metadata: Self.metadata(finance, state: state),
                    subscription: .init(spaceID: space, id: subscription.id),
                    effective: FinancialDateRange(start: start, end: end),
                    charge: EstimateRange(low: money, target: money, high: money)))
        }

        func evaluate() throws -> FinancialCalculationResult<SubscriptionCostCalculation> {
            var records = SubscriptionCostRecords()
            records.recurrenceTerms = recurrenceTerms
            records.terms = prices
            records.calendar = calendar
            records.actualLinks = actualLinks
            let input = SubscriptionCostInput(
                subscription: subscription, rule: rule, period: period, ledger: ledger, records: records)
            let context = try FinancialCalculationContext(
                basis: finance.basis, cutoff: cutoff, reportingCurrency: .usd)
            return try SubscriptionCostEngine.evaluate(input, context: context, current: finance.basis)
        }
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    private static func decimal(_ text: String) throws -> ExactRational {
        ExactRational(try ExactDecimal(text))
    }

    private static func yearlyScenario() throws -> Scenario {
        let year = try FinancialDateRange(start: date(2026, 1, 1), end: date(2026, 12, 31))
        var scenario = try Scenario(
            schedule: .yearly(every: 1, month: 1, day: 1), termsEffective: year, period: year,
            cutoff: date(2026, 10, 1))
        try scenario.addPrice("120", from: date(2026, 1, 1), to: date(2026, 12, 31))
        return scenario
    }

    // G-planning-plans-subs-11: the occurrence records that decide a slot state are captured read inputs.
    @Test func resultCapturesTheOccurrenceRecordsOfTheCalendar() throws {
        var scenario = try Self.yearlyScenario()
        let occurrence = try Occurrence(
            metadata: scenario.finance.metadata,
            key: OccurrenceKey(
                rule: .init(spaceID: scenario.space, id: scenario.rule.id),
                termsRevision: scenario.terms.metadata.revision, slot: Self.date(2026, 1, 1)),
            outcome: .skipped)
        scenario.calendar = CalendarExpansionContext(existing: [occurrence])
        let result = try scenario.evaluate()
        let expected = FinancialInputCapture.record(
            ScopedReference(spaceID: scenario.space, id: occurrence.id), metadata: occurrence.metadata)
        #expect(result.context.inputs.contains(expected))
    }

    // G-planning-plans-subs-15: the nominal slot date selects the price term and is the reported date.
    @Test func postponedSlotKeepsItsNominalDateAndPriceTerm() throws {
        let january = try FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 1, 31))
        var scenario = try Scenario(
            schedule: .monthly(every: 1, day: 31),
            termsEffective: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            period: january, cutoff: Self.date(2026, 1, 31))
        try scenario.addPrice("100", from: Self.date(2026, 1, 1), to: Self.date(2026, 1, 31))
        try scenario.addPrice("200", from: Self.date(2026, 2, 1), to: Self.date(2026, 12, 31))
        let key = OccurrenceKey(
            rule: .init(spaceID: scenario.space, id: scenario.rule.id),
            termsRevision: scenario.terms.metadata.revision, slot: try Self.date(2026, 1, 31))
        scenario.calendar = CalendarExpansionContext(
            overrides: [CalendarOverride(key: key, dueDate: try Self.date(2026, 2, 2))])
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target?.value == (try Self.decimal("100")))
        #expect(result.value?.scheduledDates == [try Self.date(2026, 1, 31)])
        #expect(result.gaps.isEmpty)
    }

    // F458: a rule without financial effect gives an unknown scheduled range and a gap.
    @Test func trashedRecurrenceRuleGivesAnUnknownScheduledRangeAndAGap() throws {
        var scenario = try Scenario(
            schedule: .yearly(every: 1, month: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2026, 10, 1), ruleState: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        try scenario.addPrice("120", from: Self.date(2026, 1, 1), to: Self.date(2026, 12, 31))
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target == nil)
        #expect(result.gaps.contains("subscription inactive recurrence rule"))
    }

    // F433: the scheduled view lists the calendar charges of the period; a paid slot stays in it, and the actual view
    // is separate.
    @Test func pastPaidSlotShowsAsScheduledAndAsActual() throws {
        var scenario = try Self.yearlyScenario()
        let event = try scenario.finance.expense("120")
        let part = try #require(event.components.first)
        scenario.ledger = try LedgerBook(
            spaceID: scenario.space, accounts: [scenario.finance.account], units: [scenario.finance.unit],
            openings: [scenario.finance.opening], events: [event])
        let link = try SubscriptionActualLink(
            metadata: scenario.finance.metadata,
            subscription: .init(spaceID: scenario.space, id: scenario.subscription.id),
            actual: .init(spaceID: scenario.space, id: part.id), share: Money("120", currency: .usd))
        scenario.actualLinks = [link]
        let occurrence = try Occurrence(
            metadata: scenario.finance.metadata,
            key: OccurrenceKey(
                rule: .init(spaceID: scenario.space, id: scenario.rule.id),
                termsRevision: scenario.terms.metadata.revision, slot: Self.date(2026, 1, 1)),
            outcome: .actual(.init(spaceID: scenario.space, id: event.id)))
        scenario.calendar = CalendarExpansionContext(existing: [occurrence])
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target?.value == (try Self.decimal("120")))
        #expect(result.value?.actual.value == (try Self.decimal("120")))
    }

    // F430: a price term that is archived still has financial effect.
    @Test func archivedPriceTermIsUsedBySlots() throws {
        var scenario = try Scenario(
            schedule: .yearly(every: 1, month: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2026, 10, 1))
        try scenario.addPrice("120", from: Self.date(2026, 1, 1), to: Self.date(2026, 12, 31), state: .archived)
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target?.value == (try Self.decimal("120")))
        #expect(result.value?.normalizedMonthly.target?.value == (try Self.decimal("10")))
        #expect(result.gaps.isEmpty)
    }

    // F430: the calendar skips an archived rule, so the engine reports an unknown schedule and a gap, not a zero.
    @Test func archivedRuleGivesAnUnknownScheduledRangeAndAGap() throws {
        var scenario = try Scenario(
            schedule: .yearly(every: 1, month: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2026, 10, 1), ruleState: .archived)
        try scenario.addPrice("120", from: Self.date(2026, 1, 1), to: Self.date(2026, 12, 31))
        let slots = try ObligationCalendar.expand(
            rule: scenario.rule, terms: scenario.recurrenceTerms, within: scenario.period)
        let result = try scenario.evaluate()
        #expect(slots.isEmpty)
        #expect(result.value?.scheduled.target == nil)
        #expect(result.gaps.contains("subscription inactive recurrence rule"))
    }

    @Test func archivedRecurrenceTermsGiveAnUnknownScheduledRangeAndAGap() throws {
        var scenario = try Self.yearlyScenario()
        let archived = try RecurrenceTerms(
            id: scenario.terms.id,
            metadata: Scenario.metadata(scenario.finance, state: .archived), effective: scenario.terms.effective,
            settings: scenario.terms.settings)
        scenario.recurrenceTerms = [.init(terms: archived)]
        let slots = try ObligationCalendar.expand(
            rule: scenario.rule, terms: scenario.recurrenceTerms, within: scenario.period)
        let result = try scenario.evaluate()
        #expect(slots.isEmpty)
        #expect(result.value?.scheduled.target == nil)
        #expect(result.gaps.contains("subscription inactive recurrence terms"))
    }

    // G-planning-plans-subs-14: a slot without effective terms keeps its date.
    @Test func slotWithoutEffectiveTermsKeepsItsDate() throws {
        var scenario = try Scenario(
            schedule: .yearly(every: 1, month: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2026, 10, 1))
        try scenario.addPrice("120", from: Self.date(2026, 7, 1), to: Self.date(2026, 12, 31))
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target == nil)
        #expect(result.value?.scheduledDates == [try Self.date(2026, 1, 1)])
        #expect(result.gaps.contains("subscription terms missing"))
    }

    // F429: only terms with financial effect take part in the overlap check.
    @Test func trashedTermOverlappingItsReplacementDoesNotFailEvaluation() throws {
        var scenario = try Self.yearlyScenario()
        try scenario.addPrice(
            "90", from: Self.date(2026, 1, 1), to: Self.date(2026, 12, 31),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target?.value == (try Self.decimal("120")))
    }

    @Test func overlappingActiveTermsStillFailEvaluation() throws {
        var scenario = try Self.yearlyScenario()
        try scenario.addPrice("90", from: Self.date(2026, 6, 1), to: Self.date(2026, 12, 31))
        #expect(throws: DomainValidationError.self) { try scenario.evaluate() }
    }

    // G-planning-plans-subs-7: normalization is dated at the earlier of the cutoff and the period end.
    @Test func normalizationOfAnEarlierPeriodUsesTheTermOfThatPeriod() throws {
        let year = try FinancialDateRange(start: Self.date(2025, 1, 1), end: Self.date(2025, 12, 31))
        var scenario = try Scenario(
            schedule: .monthly(every: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2025, 1, 1), end: Self.date(2026, 12, 31)),
            period: year, cutoff: Self.date(2026, 6, 15))
        try scenario.addPrice("10", from: Self.date(2025, 1, 1), to: Self.date(2025, 12, 31))
        try scenario.addPrice("20", from: Self.date(2026, 1, 1), to: Self.date(2026, 12, 31))
        let result = try scenario.evaluate()
        #expect(result.value?.scheduled.target?.value == (try Self.decimal("120")))
        #expect(result.value?.normalizedMonthly.target?.value == (try Self.decimal("10")))
    }

    // G-planning-plans-subs-8: an ended subscription costs a known zero; a hole between terms stays a gap.
    @Test func endedSubscriptionHasKnownZeroNormalizedCostWithoutGap() throws {
        var scenario = try Scenario(
            schedule: .monthly(every: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2025, 1, 1), end: Self.date(2025, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2026, 6, 15))
        try scenario.addPrice("10", from: Self.date(2025, 1, 1), to: Self.date(2025, 12, 31))
        let result = try scenario.evaluate()
        #expect(result.value?.normalizedMonthly.target?.value == .zero)
        #expect(result.gaps.isEmpty)
    }

    @Test func holeBetweenTermsKeepsTheNormalizationGap() throws {
        var scenario = try Scenario(
            schedule: .monthly(every: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2025, 1, 1), end: Self.date(2026, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2026, 6, 15))
        try scenario.addPrice("10", from: Self.date(2025, 1, 1), to: Self.date(2026, 3, 31))
        try scenario.addPrice("20", from: Self.date(2026, 9, 1), to: Self.date(2026, 12, 31))
        let result = try scenario.evaluate()
        #expect(result.value?.normalizedMonthly.target == nil)
        #expect(result.gaps.contains("subscription current normalization terms"))
    }

    @Test func notStartedSubscriptionKeepsTheNormalizationGap() throws {
        var scenario = try Scenario(
            schedule: .monthly(every: 1, day: 1),
            termsEffective: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            period: FinancialDateRange(start: Self.date(2026, 1, 1), end: Self.date(2026, 12, 31)),
            cutoff: Self.date(2025, 6, 15))
        try scenario.addPrice("10", from: Self.date(2026, 1, 1), to: Self.date(2026, 12, 31))
        let result = try scenario.evaluate()
        #expect(result.gaps.contains("subscription current normalization terms"))
    }
}
