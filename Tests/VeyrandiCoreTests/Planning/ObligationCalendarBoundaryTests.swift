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
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let end = try fixture.day(9999, 12, 31)
        let window = try FinancialDateRange(start: end, end: end)
        let empty = try RecurrenceRule(metadata: metadata, name: "Empty", terms: [])
        #expect(try ObligationCalendar.expand(rule: empty, terms: [], within: window).isEmpty)
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let term = try RecurrenceTerms(metadata: metadata, effective: window, settings: settings)
        let secondMetadata = try RecordMetadata(spaceID: metadata.spaceID, revision: Revision(1))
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
            id: term.id, metadata: RecordMetadata(spaceID: SpaceID()), effective: window, settings: settings)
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
            purpose: .expense, amount: due, dates: try DateRoles(financialDate: slot.dueDate))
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
            rule: slot.key.rule, terms: ScopedReference(spaceID: rule.metadata.spaceID, id: EntityID()), slot: slot.key.slot)
        let duplicate = try Occurrence(metadata: rule.metadata, key: duplicateKey, outcome: .skipped)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window,
                context: CalendarExpansionContext(existing: [failed, duplicate]))
        }
        let wrong = CalendarPreparationRequest(
            slot: slot, terms: terms, metadata: rule.metadata,
            candidate: DraftCandidate(purpose: .income, amount: due, dates: try DateRoles(financialDate: slot.dueDate)),
            identities: request.identities)
        #expect(throws: DomainValidationError.self) { try ObligationCalendar.prepare(wrong, existing: []) }
    }

    @Test func paidWaivedCancelledAndArchiveStates() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), state: .archived)
        let date = try fixture.day(2024, 1, 1)
        let due = try Money("60", currency: .eur)
        let obligation = try Obligation(
            metadata: metadata, terms: ObligationTerms(direction: .receivable, due: due, dueDate: date))
        let waived = try ObligationCalendar.status(
            obligation: obligation, coverage: [], availableActual: [:], actualDates: [:], settlement: ObligationSettlement(waived: due),
            asOf: date)
        #expect(waived.status == .waived)
        let cancelled = try ObligationCalendar.status(
            obligation: obligation, coverage: [], availableActual: [:], actualDates: [:],
            settlement: ObligationSettlement(cancelled: due), asOf: date)
        #expect(cancelled.status == .cancelled)
        let outstanding = try ObligationCalendar.status(
            obligation: obligation, coverage: [], availableActual: [:], actualDates: [:], asOf: date)
        #expect(outstanding.remaining == due)
        #expect(outstanding.overdue.amount.isZero)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [], availableActual: [:], actualDates: [:],
                settlement: ObligationSettlement(waived: Money("61", currency: .eur)), asOf: date)
        }
    }
    @Test func archivedTermsStillCannotOverlapEffectiveRevisions() throws {
        let (rule, entry, window) = try fixture.fixture(schedule: .daily(every: 1))
        let metadata = try RecordMetadata(spaceID: rule.metadata.spaceID, revision: Revision(1), state: .archived)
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

}
