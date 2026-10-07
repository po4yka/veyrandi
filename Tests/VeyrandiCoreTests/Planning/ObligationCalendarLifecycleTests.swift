import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Obligation calendar lifecycle")
struct ObligationCalendarLifecycleTests {
    func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    /// Terms for one rule, one record per effective range, all with the same schedule.
    func rule(
        metadata: RecordMetadata, schedule: RecurrenceSchedule, ranges: [FinancialDateRange],
        missingDay: MissingDayPolicy = .lastValidDay, clock: ScheduleClock? = nil
    ) throws -> (RecurrenceRule, [RecurrenceTerms]) {
        let settings = try RecurrenceSettings(
            schedule: schedule, clock: clock ?? ScheduleClock(timeZoneIdentifier: "UTC"), missingDay: missingDay)
        let terms = try ranges.enumerated().map { offset, range in
            let revisioned = try RecordMetadata(
                spaceID: metadata.spaceID, revision: Revision(UInt64(offset)), state: metadata.state)
            return try RecurrenceTerms(metadata: revisioned, effective: range, settings: settings)
        }
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Bill",
            terms: terms.map { ScopedReference(spaceID: metadata.spaceID, id: $0.id) })
        return (rule, terms)
    }

    @Test func sharedAnchorKeepsPhaseAcrossTermsRevisions() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let first = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 31))
        let second = try FinancialDateRange(start: day(2024, 2, 1), end: day(2024, 2, 29))
        let (rule, terms) = try rule(metadata: metadata, schedule: .interval(days: 10), ranges: [first, second])
        let anchor = try day(2024, 1, 1)
        let window = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 2, 29))
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: terms.map { AnchoredRecurrenceTerms(terms: $0, anchor: anchor) }, within: window)
        let expected = [
            try day(2024, 1, 1), try day(2024, 1, 11), try day(2024, 1, 21), try day(2024, 1, 31),
            try day(2024, 2, 10), try day(2024, 2, 20),
        ]
        #expect(slots.map(\.dueDate) == expected)
    }

    let trashedState = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 1))

    func metadata(_ spaceID: SpaceID, _ state: LifecycleState = .active) throws -> RecordMetadata {
        try RecordMetadata(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state)
    }

    /// One daily terms record over January 2024 with the given lifecycle states for the rule and the terms.
    func januaryDaily(
        ruleState: LifecycleState, termsState: LifecycleState
    ) throws -> (RecurrenceRule, AnchoredRecurrenceTerms, FinancialDateRange) {
        let spaceID = SpaceID()
        let window = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 3))
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let termsMetadata = try metadata(spaceID, termsState)
        let terms = try RecurrenceTerms(metadata: termsMetadata, effective: window, settings: settings)
        let rule = try RecurrenceRule(
            metadata: metadata(spaceID, ruleState), name: "Bill",
            terms: [ScopedReference(spaceID: spaceID, id: terms.id)])
        return (rule, AnchoredRecurrenceTerms(terms: terms, anchor: window.start), window)
    }

    @Test func archivedRuleAndTermsKeepTheirSlotsAndTrashedHaveNone() throws {
        let cases: [(LifecycleState, LifecycleState, Int)] = [
            (.archived, .archived, 3), (.archived, .active, 3), (.active, .archived, 3),
            (trashedState, .active, 0), (.active, trashedState, 0), (.archived, trashedState, 0),
        ]
        for (ruleState, termsState, count) in cases {
            let (rule, entry, window) = try januaryDaily(ruleState: ruleState, termsState: termsState)
            let slots = try ObligationCalendar.expand(rule: rule, terms: [entry], within: window)
            #expect(slots.count == count, "rule \(ruleState), terms \(termsState)")
        }
    }

    func occurrence(
        rule: RecurrenceRule, slot: FinancialDate, revision: UInt64 = 0, state: LifecycleState = .active,
        outcome: OccurrenceOutcome = .pending
    ) throws -> Occurrence {
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id), termsRevision: Revision(revision),
            slot: slot)
        return try Occurrence(metadata: metadata(rule.metadata.spaceID, state), key: key, outcome: outcome)
    }

    func preparationRequest(for slot: CalendarSlot, in rule: RecurrenceRule) throws -> CalendarPreparationRequest {
        let due = try Money("60", currency: .eur)
        return CalendarPreparationRequest(
            slot: slot, terms: try ObligationTerms(direction: .payable, due: due, dueDate: slot.dueDate),
            metadata: rule.metadata,
            candidate: DraftCandidate(
                purpose: .expense, amount: due, dates: try DateRoles(financialDate: slot.dueDate)),
            identities: CalendarPreparationIDs(occurrence: EntityID(), obligation: EntityID(), draft: EntityID()))
    }

    @Test func trashedOccurrenceDoesNotRecordTheSlot() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let first = try day(2024, 1, 1)
        let skipped = try occurrence(rule: rule, slot: first, state: trashedState, outcome: .skipped)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(existing: [skipped]))
        #expect(slots.first?.state == .planned)
        let effective = try occurrence(rule: rule, slot: first, revision: 7, outcome: .skipped)
        let both = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window,
            context: CalendarExpansionContext(existing: [skipped, effective]))
        #expect(both.first?.state == .existing(.skipped))
        let archived = try occurrence(rule: rule, slot: first, state: .archived, outcome: .skipped)
        let kept = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(existing: [archived]))
        #expect(kept.first?.state == .existing(.skipped))
    }

    @Test func preparationRejectsTrashedMatchWhateverItsOutcome() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        let request = try preparationRequest(for: slot, in: rule)
        let spaceID = rule.metadata.spaceID
        let outcomes: [OccurrenceOutcome] = [
            .pending, .skipped, .failed(reason: "Save failed"),
            .obligation(ScopedReference(spaceID: spaceID, id: EntityID())),
            .actual(ScopedReference(spaceID: spaceID, id: EntityID())),
            .draft(ScopedReference(spaceID: spaceID, id: EntityID())),
            .prepared(
                obligation: ScopedReference(spaceID: spaceID, id: EntityID()),
                draft: ScopedReference(spaceID: spaceID, id: EntityID())),
        ]
        for outcome in outcomes {
            let removed = try occurrence(rule: rule, slot: slot.key.slot, state: trashedState, outcome: outcome)
            #expect(throws: DomainValidationError.invalidState("unavailable occurrence")) {
                try ObligationCalendar.prepare(request, existing: [removed], retryFailed: true)
            }
        }
        let removed = try occurrence(rule: rule, slot: slot.key.slot, state: trashedState, outcome: .skipped)
        let effective = try occurrence(rule: rule, slot: slot.key.slot, revision: 7, outcome: .skipped)
        #expect(try ObligationCalendar.prepare(request, existing: [removed, effective]) == .existing(effective))
    }
}
