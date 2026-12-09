import Foundation
import Testing
import VeyrandiCore

@Suite("Obligation calendar boundaries")
struct ObligationCalendarBoundaryTests {
    let fixture = ObligationCalendarTests()

    @Test func annualClampSkipAndCustomInterval() throws {
        let (rule, original, _) = try fixture.fixture(schedule: .yearly(every: 1, month: 2, day: 29))
        let range = try FinancialDateRange(start: fixture.day(2023, 1, 1), end: fixture.day(2025, 3, 1))
        let term = try RecurrenceTerms(
            id: original.terms.id, metadata: original.terms.metadata,
            effective: range, settings: original.terms.settings)
        let dates = try ObligationCalendar.expand(
            rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: range)
        #expect(
            dates.map(\.dueDate) == [
                try fixture.day(2023, 2, 28), try fixture.day(2024, 2, 29), try fixture.day(2025, 2, 28),
            ])
        let skippedSettings = try RecurrenceSettings(
            schedule: .yearly(every: 1, month: 2, day: 29), clock: original.terms.settings.clock, missingDay: .skip)
        let skipped = try RecurrenceTerms(
            id: term.id, metadata: term.metadata, effective: range, settings: skippedSettings)
        #expect(
            try ObligationCalendar.expand(
                rule: rule, terms: [AnchoredRecurrenceTerms(terms: skipped, anchor: skipped.effective.start)],
                within: range
            )
            .map(\.dueDate) == [fixture.day(2024, 2, 29)])
        let (intervalRule, interval, _) = try fixture.fixture(schedule: .interval(days: 10))
        let intervalWindow = try FinancialDateRange(start: fixture.day(2024, 1, 20), end: fixture.day(2024, 2, 1))
        #expect(
            try ObligationCalendar.expand(rule: intervalRule, terms: [interval], within: intervalWindow).map(\.dueDate)
                == [fixture.day(2024, 1, 21), fixture.day(2024, 1, 31)])
        let (monthly, monthTerms, window) = try fixture.fixture(schedule: .monthly(every: 1, day: 31), missing: .skip)
        #expect(try ObligationCalendar.expand(rule: monthly, terms: [monthTerms], within: window).count == 2)
    }

    @Test func emptyFinalDayAndOverlappingTerms() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let end = try fixture.day(9999, 12, 31)
        let window = try FinancialDateRange(start: end, end: end)
        let empty = try RecurrenceRule(metadata: metadata, name: "Empty", terms: [])
        #expect(try ObligationCalendar.expand(rule: empty, terms: [], within: window).isEmpty)
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let term = try RecurrenceTerms(metadata: metadata, effective: window, settings: settings)
        let secondMetadata = try RecordMetadata(
            spaceID: metadata.spaceID, revision: Revision(1), createdAt: Date(timeIntervalSince1970: 0))
        let second = try RecurrenceTerms(metadata: secondMetadata, effective: window, settings: settings)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Last day", terms: [ScopedReference(spaceID: metadata.spaceID, id: term.id)])
        #expect(
            try ObligationCalendar.expand(
                rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: window
            )
            .map(\.dueDate) == [end])
        let overlapping = try RecurrenceRule(
            metadata: metadata, name: "Overlap",
            terms: [
                ScopedReference(spaceID: metadata.spaceID, id: term.id),
                ScopedReference(spaceID: metadata.spaceID, id: second.id),
            ])
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: overlapping,
                terms: [
                    AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start),
                    AnchoredRecurrenceTerms(terms: second, anchor: second.effective.start),
                ], within: window)
        }
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(rule: rule, terms: [], within: window)
        }
        let foreign = try RecurrenceTerms(
            id: term.id, metadata: RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0)),
            effective: window, settings: settings)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: rule, terms: [AnchoredRecurrenceTerms(terms: foreign, anchor: foreign.effective.start)],
                within: window)
        }
    }

    @Test func failureNeedsExplicitRetryAndPreparedOutcomeKeepsIdentity() throws {
        let (rule, entry, window) = try fixture.fixture(schedule: .daily(every: 1))
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        let failed = try Occurrence(metadata: rule.metadata, key: slot.key, outcome: .failed(reason: "Save failed"))
        let due = try Money("60", currency: .eur)
        let terms = try ObligationTerms(direction: .payable, due: due, dueDate: slot.dueDate)
        let candidate = DraftCandidate(
            purpose: .expense, amount: due,
            dates: try DateRoles(financialDate: slot.dueDate, recordedAt: Date(timeIntervalSince1970: 0)))
        let request = CalendarPreparationRequest(
            slot: slot, terms: terms, metadata: rule.metadata, candidate: candidate,
            identities: CalendarPreparationIDs(occurrence: EntityID(), obligation: EntityID(), draft: EntityID()),
            expectedOccurrenceRevision: failed.metadata.revision)
        #expect(try ObligationCalendar.prepare(request, existing: [failed]) == .existing(failed))
        let retry = try ObligationCalendar.prepare(request, existing: [failed], retryFailed: true)
        guard case .prepared(let occurrence, _, _) = retry else { Issue.record("Retry must prepare"); return }
        #expect(occurrence.id == failed.id)
        #expect(occurrence.metadata.revision == Revision(1))
        let duplicateKey = OccurrenceKey(
            rule: slot.key.rule, terms: ScopedReference(spaceID: rule.metadata.spaceID, id: EntityID()),
            slot: slot.key.slot)
        let duplicate = try Occurrence(metadata: rule.metadata, key: duplicateKey, outcome: .skipped)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window,
                context: CalendarExpansionContext(existing: [failed, duplicate]))
        }
        let wrong = CalendarPreparationRequest(
            slot: slot, terms: terms, metadata: rule.metadata,
            candidate: DraftCandidate(
                purpose: .income, amount: due,
                dates: try DateRoles(financialDate: slot.dueDate, recordedAt: Date(timeIntervalSince1970: 0))),
            identities: request.identities)
        #expect(throws: DomainValidationError.self) { try ObligationCalendar.prepare(wrong, existing: []) }
    }

    @Test func paidWaivedCancelledAndArchiveStates() throws {
        let metadata = try RecordMetadata(
            spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0), state: .archived)
        let date = try fixture.day(2024, 1, 1)
        let due = try Money("60", currency: .eur)
        let obligation = try Obligation(
            metadata: metadata, terms: ObligationTerms(direction: .receivable, due: due, dueDate: date))
        let waived = try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none, settlement: ObligationSettlement(waived: due),
            asOf: date)
        #expect(waived.status == .waived)
        let cancelled = try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none,
            settlement: ObligationSettlement(cancelled: due), asOf: date)
        #expect(cancelled.status == .cancelled)
        let outstanding = try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none, asOf: date)
        #expect(outstanding.remaining == due)
        #expect(outstanding.overdue.amount.isZero)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [], actuals: .none,
                settlement: ObligationSettlement(waived: Money("61", currency: .eur)), asOf: date)
        }
    }
    @Test func archivedTermsStillCannotOverlapEffectiveRevisions() throws {
        let (rule, entry, window) = try fixture.fixture(schedule: .daily(every: 1))
        let metadata = try RecordMetadata(
            spaceID: rule.metadata.spaceID, revision: Revision(1), createdAt: Date(timeIntervalSince1970: 0),
            state: .archived)
        let historical = try RecurrenceTerms(metadata: metadata, effective: window, settings: entry.terms.settings)
        let complete = try RecurrenceRule(
            id: rule.id, metadata: rule.metadata, name: rule.name,
            terms: rule.terms + [ScopedReference(spaceID: metadata.spaceID, id: historical.id)])
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: complete,
                terms: [entry, AnchoredRecurrenceTerms(terms: historical, anchor: historical.effective.start)],
                within: window)
        }
    }

    typealias YMD = [Int]

    struct PhaseCase: Sendable, CustomTestStringConvertible {
        let name: String
        let schedule: RecurrenceSchedule
        let anchor: YMD
        let effectiveStart: YMD
        let window: [YMD]
        let expected: [YMD]
        var testDescription: String { name }
    }

    static let phaseCases: [PhaseCase] = [
        PhaseCase(
            name: "monthly every 2, window starts off phase", schedule: .monthly(every: 2, day: 15),
            anchor: [2024, 1, 1], effectiveStart: [2024, 1, 1], window: [[2024, 4, 10], [2024, 12, 31]],
            expected: [[2024, 5, 15], [2024, 7, 15], [2024, 9, 15], [2024, 11, 15]]),
        PhaseCase(
            name: "monthly every 2, window starts after the slot day", schedule: .monthly(every: 2, day: 15),
            anchor: [2024, 1, 1], effectiveStart: [2024, 1, 1], window: [[2024, 5, 16], [2024, 9, 30]],
            expected: [[2024, 7, 15], [2024, 9, 15]]),
        PhaseCase(
            name: "monthly every 3 clamps to the month end", schedule: .monthly(every: 3, day: 31),
            anchor: [2024, 1, 1], effectiveStart: [2024, 1, 1], window: [[2024, 2, 15], [2025, 2, 1]],
            expected: [[2024, 4, 30], [2024, 7, 31], [2024, 10, 31], [2025, 1, 31]]),
        PhaseCase(
            name: "yearly every 2", schedule: .yearly(every: 2, month: 3, day: 10),
            anchor: [2024, 1, 1], effectiveStart: [2024, 1, 1], window: [[2025, 1, 1], [2029, 12, 31]],
            expected: [[2026, 3, 10], [2028, 3, 10]]),
        PhaseCase(
            name: "yearly every 4", schedule: .yearly(every: 4, month: 3, day: 10),
            anchor: [2024, 1, 1], effectiveStart: [2024, 1, 1], window: [[2025, 6, 1], [2033, 1, 1]],
            expected: [[2028, 3, 10], [2032, 3, 10]]),
        PhaseCase(
            name: "yearly every 2 keeps the phase of an earlier anchor", schedule: .yearly(every: 2, month: 3, day: 10),
            anchor: [2023, 6, 1], effectiveStart: [2024, 1, 1], window: [[2024, 1, 1], [2028, 12, 31]],
            expected: [[2025, 3, 10], [2027, 3, 10]]),
        PhaseCase(
            name: "weekly every 2 from a Wednesday anchor", schedule: .weekly(every: 2, weekdays: [1, 3, 5]),
            anchor: [2024, 1, 3], effectiveStart: [2024, 1, 3], window: [[2024, 1, 1], [2024, 2, 4]],
            expected: [
                [2024, 1, 3], [2024, 1, 5], [2024, 1, 15], [2024, 1, 17], [2024, 1, 19], [2024, 1, 29],
                [2024, 1, 31], [2024, 2, 2],
            ]),
        PhaseCase(
            name: "weekly every 2, window starts mid-cycle", schedule: .weekly(every: 2, weekdays: [1, 3, 5]),
            anchor: [2024, 1, 3], effectiveStart: [2024, 1, 3], window: [[2024, 1, 24], [2024, 2, 18]],
            expected: [[2024, 1, 29], [2024, 1, 31], [2024, 2, 2], [2024, 2, 12], [2024, 2, 14], [2024, 2, 16]]),
        PhaseCase(
            name: "weekly every 3 with Wednesday and Sunday", schedule: .weekly(every: 3, weekdays: [3, 7]),
            anchor: [2024, 1, 3], effectiveStart: [2024, 1, 3], window: [[2024, 1, 10], [2024, 2, 18]],
            expected: [[2024, 1, 24], [2024, 1, 28], [2024, 2, 14], [2024, 2, 18]]),
    ]

    func date(_ parts: YMD) throws -> FinancialDate { try fixture.day(parts[0], parts[1], parts[2]) }

    func entry(
        schedule: RecurrenceSchedule, anchor: FinancialDate, start: FinancialDate, end: FinancialDate
    ) throws -> (RecurrenceRule, AnchoredRecurrenceTerms) {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let settings = try RecurrenceSettings(schedule: schedule, clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let terms = try RecurrenceTerms(
            metadata: metadata, effective: FinancialDateRange(start: start, end: end), settings: settings)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Phase", terms: [ScopedReference(spaceID: metadata.spaceID, id: terms.id)])
        return (rule, AnchoredRecurrenceTerms(terms: terms, anchor: anchor))
    }

    @Test(arguments: phaseCases) func intervalsKeepThePhaseOfTheAnchor(_ phase: PhaseCase) throws {
        let (rule, anchored) = try entry(
            schedule: phase.schedule, anchor: date(phase.anchor), start: date(phase.effectiveStart),
            end: fixture.day(2040, 12, 31))
        let window = try FinancialDateRange(start: date(phase.window[0]), end: date(phase.window[1]))
        let slots = try ObligationCalendar.expand(rule: rule, terms: [anchored], within: window)
        #expect(try slots.map(\.dueDate) == phase.expected.map(date))
    }

    @Test func slotsWithEqualDueDatesSortByNominalSlot() throws {
        let (rule, anchored, _) = try fixture.fixture(schedule: .daily(every: 1))
        let ruleRef = ScopedReference<RecurrenceRule>(spaceID: rule.metadata.spaceID, id: rule.id)
        let termsRef = ScopedReference<RecurrenceTerms>(spaceID: rule.metadata.spaceID, id: anchored.terms.id)
        let third = OccurrenceKey(rule: ruleRef, terms: termsRef, slot: try fixture.day(2024, 1, 3))
        let moved = CalendarOverride(key: third, dueDate: try fixture.day(2024, 1, 1))
        let window = try FinancialDateRange(start: fixture.day(2024, 1, 1), end: fixture.day(2024, 1, 3))
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [anchored], within: window, context: CalendarExpansionContext(overrides: [moved]))
        #expect(try slots.map(\.key.slot) == [date([2024, 1, 1]), date([2024, 1, 3]), date([2024, 1, 2])])
        #expect(try slots.map(\.dueDate) == [date([2024, 1, 1]), date([2024, 1, 1]), date([2024, 1, 2])])
    }

    @Test(arguments: [
        (RecurrenceSchedule.daily(every: 1), [2024, 1, 5], 5), (.interval(days: 2), [2024, 1, 9], 5),
        (.weekly(every: 1, weekdays: [1, 3]), [2024, 1, 14], 4), (.monthly(every: 1, day: 5), [2024, 4, 30], 4),
        (.yearly(every: 1, month: 1, day: 1), [2027, 12, 31], 4),
    ])
    func slotLimitAcceptsExactlyTheCountAndRejectsOneBelow(
        schedule: RecurrenceSchedule, windowEnd: YMD, count: Int
    ) throws {
        let (rule, anchored) = try entry(
            schedule: schedule, anchor: fixture.day(2024, 1, 1), start: fixture.day(2024, 1, 1),
            end: fixture.day(2040, 12, 31))
        let window = try FinancialDateRange(start: fixture.day(2024, 1, 1), end: date(windowEnd))
        let exact = try ObligationCalendar.expand(
            rule: rule, terms: [anchored], within: window, context: CalendarExpansionContext(maximumSlots: count))
        #expect(exact.count == count)
        #expect(throws: DomainValidationError.outOfRange("calendar slot limit")) {
            try ObligationCalendar.expand(
                rule: rule, terms: [anchored], within: window,
                context: CalendarExpansionContext(maximumSlots: count - 1))
        }
    }
}
