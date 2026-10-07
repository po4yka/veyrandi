import Testing
import VeyrandiCore

@Suite struct HabitWarrantyTests {
    @Test func avoidedBaselineAndUnknownSlotsRemainEstimates() throws {
        let base = try FinancialEngineFixture()
        let end = try base.day.adding(days: 2)
        let recurrenceTerms = try RecurrenceTerms(
            metadata: base.metadata,
            effective: .init(start: base.day, end: end),
            settings: .init(
                schedule: .daily(every: 1),
                clock: .init(timeZoneIdentifier: "UTC")))
        let recurrence = try RecurrenceRule(
            metadata: base.metadata, name: "Daily",
            terms: [.init(spaceID: base.metadata.spaceID, id: recurrenceTerms.id)])
        let rule = try HabitRule(
            metadata: base.metadata, name: "Synthetic habit",
            recurrence: .init(spaceID: base.metadata.spaceID, id: recurrence.id),
            baselineCost: Money("5", currency: .usd))
        let occurrence = try HabitOccurrence(
            metadata: base.metadata,
            rule: .init(spaceID: base.metadata.spaceID, id: rule.id), slot: base.day,
            outcome: .avoided(estimatedCost: nil))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: end, reportingCurrency: .usd)
        let read = HabitCalculationRead(
            source: try .init(context: context, ledger: base.book), rule: rule,
            schedule: .init(rule: recurrence, terms: [.init(terms: recurrenceTerms, anchor: base.day)]),
            history: .init(period: try .init(start: base.day, end: end), occurrences: [occurrence]))
        let result = try LifeCalculationEngine.habit(read, currentReadBasis: base.basis)
        #expect(result.value?.estimatedAvoidedCost.value == (try ExactRational(ExactDecimal("5"))))
        #expect(result.value?.unknown == 2)
        #expect(result.value?.longestAvoidedStreak == 1)
        #expect(result.coverage != .complete)
    }
    @Test func warrantyKeepsInclusiveExpiryAndRemainingDays() throws {
        let base = try FinancialEngineFixture()
        let item = try OwnedItem(metadata: base.metadata, definition: .init(name: "Synthetic item"))
        let terms = try WarrantyTerms(
            metadata: base.metadata, item: .init(spaceID: base.metadata.spaceID, id: item.id),
            coverage: .init(starts: base.day, expires: base.day.adding(days: 10), conditions: "User terms"))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let result = try LifeCalculationEngine.warranty(
            context: context, item: item, terms: terms, currentReadBasis: base.basis)
        #expect(result.value?.status == .inDateRange)
        #expect(result.value?.daysRemaining == 10)
    }
}

// F809: the warranty boundary cases are in WarrantyReviewTests.
extension HabitWarrantyTests {
    private func avoided(_ fixture: HabitReviewFixture, _ offsets: [Int]) throws -> [HabitOccurrence] {
        try offsets.map { try fixture.occurrence($0, .avoided(estimatedCost: nil)) }
    }

    @Test func linkedConsumptionHasNoGapAndUnlinkedConsumptionIsDisclosed() throws {
        let fixture = try HabitReviewFixture(days: 3, baseline: Money("5", currency: .usd))
        let event = try fixture.event(.expense)
        let linked = try fixture.consumed(0, by: event)
        let unlinked = try fixture.occurrence(1, .consumed(actual: nil))
        let rest = try avoided(fixture, [2])
        let withLink = try fixture.calculate(fixture.read(occurrences: [linked] + rest, events: [event]))
        #expect(withLink.value?.consumed == 1)
        // Slot 1 has no record, so its unrecorded outcome is the only gap.
        #expect(withLink.gaps == ["habit-unrecorded-outcome"])
        let withoutLink = try fixture.calculate(fixture.read(occurrences: [unlinked, linked] + rest, events: [event]))
        #expect(withoutLink.value?.consumed == 2)
        #expect(withoutLink.gaps == ["habit-unlinked-consumption"])
    }

    @Test func pausedDatesAreNotSlotsAndNeverUnknown() throws {
        let paused = try FinancialDateRange(
            start: FinancialEngineFixture().day.adding(days: 1), end: FinancialEngineFixture().day.adding(days: 2))
        let fixture = try HabitReviewFixture(days: 5, pauses: [paused], baseline: Money("5", currency: .usd))
        let result = try fixture.calculate(fixture.read(occurrences: avoided(fixture, [0, 3, 4])))
        let summary = try #require(result.value)
        #expect(summary.slots.count == 3)
        #expect(summary.unknown == 0)
        #expect(summary.avoided == 3)
        #expect(summary.longestAvoidedStreak == 3)
        #expect(summary.estimatedAvoidedCost.value == (try ExactRational(ExactDecimal("15"))))
        #expect(result.gaps.isEmpty)
    }

    @Test func consumedSlotEndsTheCurrentStreakButNotTheLongest() throws {
        let fixture = try HabitReviewFixture(days: 5)
        let event = try fixture.event(.expense)
        let middle = try avoided(fixture, [0, 1, 3, 4]) + [fixture.consumed(2, by: event)]
        let summary = try #require(fixture.calculate(fixture.read(occurrences: middle, events: [event])).value)
        #expect(summary.longestAvoidedStreak == 2)
        #expect(summary.currentAvoidedStreak == 2)
        let last = try avoided(fixture, [0, 1, 2, 3]) + [fixture.consumed(4, by: event)]
        let ended = try #require(fixture.calculate(fixture.read(occurrences: last, events: [event])).value)
        #expect(ended.longestAvoidedStreak == 4)
        #expect(ended.currentAvoidedStreak == 0)
    }

    @Test func unrecordedSlotIsUnknownBreaksTheStreakAndLowersCoverage() throws {
        let fixture = try HabitReviewFixture(days: 4, baseline: Money("5", currency: .usd))
        let result = try fixture.calculate(fixture.read(occurrences: avoided(fixture, [0, 2, 3])))
        let summary = try #require(result.value)
        #expect(summary.unknown == 1)
        #expect(summary.longestAvoidedStreak == 2)
        #expect(summary.currentAvoidedStreak == 2)
        #expect(result.gaps == ["habit-unrecorded-outcome"])
        #expect(result.coverage != .complete)
    }
}
