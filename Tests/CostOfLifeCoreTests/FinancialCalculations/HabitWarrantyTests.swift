import CostOfLifeCore
import Testing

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
