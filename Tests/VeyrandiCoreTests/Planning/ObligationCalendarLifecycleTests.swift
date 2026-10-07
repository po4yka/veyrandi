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
}
