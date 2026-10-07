import Testing
import VeyrandiCore

@Suite struct HabitReviewTests {
    // F463
    @Test func removedOccurrenceOnAPausedDateHasNoEffect() throws {
        let fixture = try HabitReviewFixture(pauses: [
            .init(start: .init(year: 2026, month: 10, day: 2), end: .init(year: 2026, month: 10, day: 2))
        ])
        let removed = try fixture.occurrence(1, .avoided(estimatedCost: nil), metadata: fixture.removed())
        let result = try fixture.calculate(fixture.read(occurrences: [removed]))
        #expect(result.value?.slots.count == 4)
    }

    @Test func removedOccurrenceOfAnotherRuleHasNoEffect() throws {
        let fixture = try HabitReviewFixture()
        let other = ScopedReference<HabitRule>(spaceID: fixture.space, id: EntityID())
        let removed = try fixture.occurrence(1, .avoided(estimatedCost: nil), metadata: fixture.removed(), rule: other)
        let result = try fixture.calculate(fixture.read(occurrences: [removed]))
        #expect(result.value?.avoided == 0)
    }

    @Test func effectiveOccurrenceOfAnotherRuleStillFails() throws {
        let fixture = try HabitReviewFixture()
        let other = ScopedReference<HabitRule>(spaceID: fixture.space, id: EntityID())
        let occurrence = try fixture.occurrence(1, .avoided(estimatedCost: nil), rule: other)
        #expect(throws: DomainValidationError.missingReference("habit nominal slot")) {
            try fixture.calculate(fixture.read(occurrences: [occurrence]))
        }
    }

    @Test func removedOccurrenceOfAnotherSpaceStillFails() throws {
        let fixture = try HabitReviewFixture()
        let foreign = SpaceID()
        let occurrence = try fixture.occurrence(
            1, .avoided(estimatedCost: nil), metadata: fixture.removed(space: foreign),
            rule: .init(spaceID: foreign, id: EntityID()))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try fixture.calculate(fixture.read(occurrences: [occurrence]))
        }
    }

    // F723
    @Test func effectiveOccurrenceAfterThePeriodEndIsIgnored() throws {
        let fixture = try HabitReviewFixture(days: 10)
        let inside = try fixture.occurrence(1, .avoided(estimatedCost: nil))
        let after = try fixture.occurrence(7, .avoided(estimatedCost: nil))
        let result = try fixture.calculate(fixture.read(cutoff: 9, periodDays: 5, occurrences: [inside, after]))
        #expect(result.value?.slots.count == 5)
        #expect(result.value?.avoided == 1)
    }

    @Test func effectiveOccurrenceOnAPausedDateInsideThePeriodFails() throws {
        let paused = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 2), end: .init(year: 2026, month: 10, day: 2))
        let fixture = try HabitReviewFixture(pauses: [paused])
        let occurrence = try fixture.occurrence(1, .avoided(estimatedCost: nil))
        #expect(throws: DomainValidationError.missingReference("habit nominal slot")) {
            try fixture.calculate(fixture.read(occurrences: [occurrence]))
        }
    }

    // G-life-9
    @Test(arguments: [(ComponentPurpose.income, false), (.expense, true), (.fee, true)])
    func consumedLinkNeedsAnExpenseOrFeeComponent(_ purpose: ComponentPurpose, _ valid: Bool) throws {
        let fixture = try HabitReviewFixture()
        let event = try fixture.event(purpose)
        let read = try fixture.read(occurrences: [fixture.consumed(0, by: event)], events: [event])
        if valid {
            #expect(try fixture.calculate(read).value?.consumed == 1)
        } else {
            #expect(throws: DomainValidationError.invalidValue("habit actual coverage")) {
                try fixture.calculate(read)
            }
        }
    }

    // F461
    @Test func futureSlotsAreUpcomingAndKeepTheStreak() throws {
        let fixture = try HabitReviewFixture(days: 31, baseline: Money("5", currency: .usd))
        let avoided = try (0..<10).map { try fixture.occurrence($0, .avoided(estimatedCost: nil)) }
        let result = try fixture.calculate(fixture.read(cutoff: 9, occurrences: avoided))
        let summary = try #require(result.value)
        #expect(summary.avoided == 10)
        #expect(summary.longestAvoidedStreak == 10)
        #expect(summary.currentAvoidedStreak == 10)
        #expect(summary.unknown == 0)
        #expect(summary.upcoming == 21)
        #expect(summary.slots.count == 31)
        #expect(result.gaps.isEmpty)
        #expect(result.coverage == .complete)
    }

    // F485: characterization of the occurrence and event lookups on a large history.
    @Test func largeHistoryKeepsExactCounts() throws {
        let fixture = try HabitReviewFixture(days: 5000)
        let events = try (0..<5000).map { _ in try fixture.event(.expense, amount: "1") }
        let occurrences = try events.enumerated().map { try fixture.consumed($0.offset, by: $0.element) }
        let read = try fixture.read(occurrences: occurrences, events: events)
        let result = try fixture.calculate(read)
        let summary = try #require(result.value)
        #expect(summary.consumed == 5000)
        #expect(summary.avoided == 0)
        #expect(summary.unknown == 0)
        #expect(summary.upcoming == 0)
        #expect(summary.slots.count == 5000)
        #expect(result.gaps.isEmpty)
    }

    // F462
    @Test func avoidedSlotWithoutAnyEstimateIsAnUnknownEstimate() throws {
        let fixture = try HabitReviewFixture(days: 1)
        let result = try fixture.calculate(
            fixture.read(occurrences: [fixture.occurrence(0, .avoided(estimatedCost: nil))]))
        #expect(result.gaps == ["habit-unknown-estimate"])
        #expect(result.value?.avoided == 1)
        #expect(result.value?.estimatedAvoidedCost.value == .zero)
    }

    @Test func estimateWithoutAReportingRateIsARateGapAndStillAvoided() throws {
        let fixture = try HabitReviewFixture(days: 1)
        let occurrence = try fixture.occurrence(0, .avoided(estimatedCost: Money("5", currency: .eur)))
        let result = try fixture.calculate(fixture.read(occurrences: [occurrence]))
        #expect(result.gaps == ["habit-rate:EUR"])
        #expect(result.value?.avoided == 1)
        #expect(result.value?.longestAvoidedStreak == 1)
        #expect(result.value?.estimatedAvoidedCost.value == .zero)
    }

    // F464: a rule version is a record revision; a stated estimate freezes the past value.
    @Test func statedEstimateSurvivesABaselineEditAndTheRuleRevisionIsCaptured() throws {
        let fixture = try HabitReviewFixture(days: 2, baseline: Money("5", currency: .usd))
        let stated = try fixture.occurrence(0, .avoided(estimatedCost: Money("3", currency: .usd)))
        let unstated = try fixture.occurrence(1, .avoided(estimatedCost: nil))
        let edited = try HabitRule(
            id: fixture.rule.id,
            metadata: RecordMetadata(
                spaceID: fixture.space, revision: Revision(1), createdAt: fixture.base.metadata.createdAt),
            name: fixture.rule.name, recurrence: fixture.rule.recurrence,
            baselineCost: Money("8", currency: .usd))
        let before = try fixture.calculate(fixture.read(occurrences: [stated, unstated]))
        let after = try fixture.calculate(fixture.read(occurrences: [stated, unstated], rule: edited))
        #expect(before.value?.estimatedAvoidedCost.value == (try ExactRational(ExactDecimal("8"))))
        #expect(after.value?.estimatedAvoidedCost.value == (try ExactRational(ExactDecimal("11"))))
        let pointer = EntityPointer(fixture.ruleReference)
        func revision(_ result: FinancialCalculationResult<HabitSummary>) -> Revision? {
            result.context.inputs.first { $0.reference == pointer }?.revision
        }
        #expect(revision(before) == Revision(0))
        #expect(revision(after) == Revision(1))
    }
}
