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

    @Test func termsAtTheSameRevisionExpandAsOneCalendar() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let settings = try RecurrenceSettings(
            schedule: .interval(days: 10), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let first = try RecurrenceTerms(
            metadata: metadata, effective: FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 31)),
            settings: settings)
        let second = try RecurrenceTerms(
            metadata: metadata, effective: FinancialDateRange(start: day(2024, 2, 1), end: day(2024, 2, 29)),
            settings: settings)
        #expect(first.metadata.revision == second.metadata.revision)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Bill",
            terms: [first, second].map { ScopedReference(spaceID: metadata.spaceID, id: $0.id) })
        let anchor = try day(2024, 1, 1)
        let window = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 2, 29))
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [second, first].map { AnchoredRecurrenceTerms(terms: $0, anchor: anchor) },
            within: window)
        let expected = [
            try day(2024, 1, 1), try day(2024, 1, 11), try day(2024, 1, 21), try day(2024, 1, 31),
            try day(2024, 2, 10), try day(2024, 2, 20),
        ]
        #expect(slots.map(\.dueDate) == expected)
        #expect(Set(slots.map(\.key)).count == expected.count)
        #expect(Set(slots.map(\.key.terms.id)) == [first.id, second.id])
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
        rule: RecurrenceRule, slot: FinancialDate, terms: EntityID<RecurrenceTerms>? = nil,
        state: LifecycleState = .active, outcome: OccurrenceOutcome = .pending
    ) throws -> Occurrence {
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
            terms: ScopedReference(spaceID: rule.metadata.spaceID, id: terms ?? rule.terms[0].id), slot: slot)
        return try Occurrence(metadata: metadata(rule.metadata.spaceID, state), key: key, outcome: outcome)
    }

    func preparationRequest(
        for slot: CalendarSlot, in rule: RecurrenceRule, metadata: RecordMetadata? = nil,
        expectedOccurrenceRevision: Revision? = nil
    ) throws -> CalendarPreparationRequest {
        let due = try Money("60", currency: .eur)
        return CalendarPreparationRequest(
            slot: slot, terms: try ObligationTerms(direction: .payable, due: due, dueDate: slot.dueDate),
            metadata: metadata ?? rule.metadata,
            candidate: DraftCandidate(
                purpose: .expense, amount: due, dates: try DateRoles(financialDate: slot.dueDate)),
            identities: CalendarPreparationIDs(occurrence: EntityID(), obligation: EntityID(), draft: EntityID()),
            expectedOccurrenceRevision: expectedOccurrenceRevision)
    }

    @Test func trashedOccurrenceDoesNotRecordTheSlot() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let first = try day(2024, 1, 1)
        let skipped = try occurrence(rule: rule, slot: first, state: trashedState, outcome: .skipped)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(existing: [skipped]))
        #expect(slots.first?.state == .planned)
        let effective = try occurrence(rule: rule, slot: first, terms: EntityID(), outcome: .skipped)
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
        let effective = try occurrence(rule: rule, slot: slot.key.slot, terms: EntityID(), outcome: .skipped)
        #expect(try ObligationCalendar.prepare(request, existing: [removed, effective]) == .existing(effective))
    }

    @Test func preparationOfAProcessedSlotNeedsItsOccurrenceList() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let processed = try occurrence(rule: rule, slot: window.start, outcome: .skipped)
        let slot = try #require(
            ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(existing: [processed])
            ).first)
        #expect(slot.state == .existing(.skipped))
        let request = try preparationRequest(for: slot, in: rule)
        #expect(try ObligationCalendar.prepare(request, existing: [processed]) == .existing(processed))
        #expect(throws: DomainValidationError.missingReference("captured occurrence")) {
            try ObligationCalendar.prepare(request, existing: [])
        }
    }

    @Test func retryChecksTheOccurrenceRevisionAndCreatesNewRecordsAtTheInitialRevision() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        let spaceID = rule.metadata.spaceID
        let failedMetadata = try RecordMetadata(
            spaceID: spaceID, revision: Revision(3), createdAt: Date(timeIntervalSince1970: 0))
        let failed = try Occurrence(metadata: failedMetadata, key: slot.key, outcome: .failed(reason: "Save failed"))
        let fresh = try metadata(spaceID)
        let request = try preparationRequest(
            for: slot, in: rule, metadata: fresh, expectedOccurrenceRevision: Revision(3))
        let result = try ObligationCalendar.prepare(request, existing: [failed], retryFailed: true)
        guard case .prepared(let occurrence, let obligation, let draft) = result else {
            Issue.record("Expected a prepared retry")
            return
        }
        #expect(occurrence.id == failed.id)
        #expect(occurrence.metadata.revision == Revision(4))
        #expect(obligation.metadata.revision == .initial)
        #expect(draft.metadata.revision == .initial)

        let stale = try preparationRequest(
            for: slot, in: rule, metadata: fresh, expectedOccurrenceRevision: Revision(2))
        #expect(throws: DomainValidationError.conflict) {
            try ObligationCalendar.prepare(stale, existing: [failed], retryFailed: true)
        }
        let missing = try preparationRequest(for: slot, in: rule, metadata: fresh)
        #expect(throws: DomainValidationError.conflict) {
            try ObligationCalendar.prepare(missing, existing: [failed], retryFailed: true)
        }
        let advanced = try RecordMetadata(
            spaceID: spaceID, revision: Revision(3), createdAt: Date(timeIntervalSince1970: 0))
        let wrongNew = try preparationRequest(
            for: slot, in: rule, metadata: advanced, expectedOccurrenceRevision: Revision(3))
        #expect(throws: DomainValidationError.invalidValue("new record revision")) {
            try ObligationCalendar.prepare(wrongNew, existing: [failed], retryFailed: true)
        }
        let first = try preparationRequest(for: slot, in: rule, metadata: fresh)
        guard case .prepared(let created, _, _) = try ObligationCalendar.prepare(first, existing: []) else {
            Issue.record("Expected a first preparation")
            return
        }
        #expect(created.metadata.revision == .initial)
    }

    @Test func staleRequestTimeConflictsAndEqualTimePasses() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        let spaceID = rule.metadata.spaceID
        func stamp(_ seconds: Double) -> Date { Date(timeIntervalSince1970: seconds) }
        let previousMetadata = try RecordMetadata(
            spaceID: spaceID, createdAt: stamp(20), updatedAt: stamp(100))
        let previous = try Occurrence(metadata: previousMetadata, key: slot.key)
        func attempt(created: Double, updated: Double) throws -> CalendarPreparation {
            let incoming = try RecordMetadata(spaceID: spaceID, createdAt: stamp(created), updatedAt: stamp(updated))
            let request = try preparationRequest(
                for: slot, in: rule, metadata: incoming, expectedOccurrenceRevision: previous.metadata.revision)
            return try ObligationCalendar.prepare(request, existing: [previous])
        }
        #expect(throws: DomainValidationError.conflict) { try attempt(created: 20, updated: 50) }
        #expect(throws: DomainValidationError.conflict) { try attempt(created: 10, updated: 10) }
        guard case .prepared(let occurrence, _, _) = try attempt(created: 20, updated: 100) else {
            Issue.record("Equal update time must prepare")
            return
        }
        #expect(occurrence.metadata.updatedAt == stamp(100))
        #expect(occurrence.metadata.createdAt == stamp(20))
    }

    /// Two daily terms records that both start at revision 0, as separately created records do.
    func twoFreshTerms() throws -> (RecurrenceRule, [AnchoredRecurrenceTerms], FinancialDateRange) {
        let spaceID = SpaceID()
        let ranges = [
            try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 10)),
            try FinancialDateRange(start: day(2024, 1, 11), end: day(2024, 1, 20)),
        ]
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let terms = try ranges.map {
            try RecurrenceTerms(metadata: metadata(spaceID), effective: $0, settings: settings)
        }
        let rule = try RecurrenceRule(
            metadata: metadata(spaceID), name: "Bill",
            terms: terms.map { ScopedReference(spaceID: spaceID, id: $0.id) })
        let entries = terms.map { AnchoredRecurrenceTerms(terms: $0, anchor: ranges[0].start) }
        return (rule, entries, try FinancialDateRange(start: ranges[0].start, end: ranges[1].end))
    }

    @Test func termsRecordsWithEqualRevisionsExpandAndKeysNameTheirTerms() throws {
        let (rule, entries, window) = try twoFreshTerms()
        let slots = try ObligationCalendar.expand(rule: rule, terms: entries, within: window)
        #expect(slots.count == 20)
        for slot in slots {
            let generating = try #require(entries.first { $0.terms.effective.contains(slot.key.slot) })
            #expect(slot.key.terms == ScopedReference(spaceID: rule.metadata.spaceID, id: generating.terms.id))
        }
    }

    @Test func editingTermsKeepsItsOccurrenceMatched() throws {
        let (rule, entries, window) = try twoFreshTerms()
        let first = try #require(entries.first)
        let slot = try day(2024, 1, 3)
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
            terms: ScopedReference(spaceID: rule.metadata.spaceID, id: first.terms.id), slot: slot)
        let recorded = try Occurrence(
            metadata: metadata(rule.metadata.spaceID), key: key, outcome: .skipped)
        let edited = try RecurrenceTerms(
            id: first.terms.id,
            metadata: RecordMetadata(
                spaceID: rule.metadata.spaceID, revision: Revision(1), createdAt: Date(timeIntervalSince1970: 0)),
            effective: first.terms.effective, settings: first.terms.settings)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [AnchoredRecurrenceTerms(terms: edited, anchor: first.anchor), entries[1]],
            within: window, context: CalendarExpansionContext(existing: [recorded]))
        #expect(slots.first { $0.key.slot == slot }?.state == .existing(.skipped))
    }

    @Test func skippedOverrideCannotAlsoMoveOrPriceTheSlot() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        func expand(_ override: CalendarOverride) throws -> [CalendarSlot] {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(overrides: [override]))
        }
        let later = try day(2024, 1, 20)
        let amount = try Money("70", currency: .eur)
        #expect(throws: DomainValidationError.invalidValue("skipped override")) {
            try expand(CalendarOverride(key: slot.key, dueDate: later, skipped: true))
        }
        #expect(throws: DomainValidationError.invalidValue("skipped override")) {
            try expand(CalendarOverride(key: slot.key, skipped: true, amount: amount))
        }
        let skipped = try expand(CalendarOverride(key: slot.key, skipped: true)).first { $0.key == slot.key }
        #expect(skipped?.state == .skipped)
        let postponed = try expand(CalendarOverride(key: slot.key, dueDate: later)).first { $0.key == slot.key }
        #expect(postponed?.dueDate == later)
        #expect(postponed?.state == .planned)
    }

    @Test func overrideFollowsTheNominalSlotAcrossTermsRecords() throws {
        let metadata = try metadata(SpaceID())
        let first = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 31))
        let second = try FinancialDateRange(start: day(2024, 2, 1), end: day(2024, 2, 29))
        let (rule, terms) = try rule(metadata: metadata, schedule: .daily(every: 1), ranges: [first, second])
        let entries = terms.map { AnchoredRecurrenceTerms(terms: $0, anchor: first.start) }
        let window = try FinancialDateRange(start: day(2024, 1, 30), end: day(2024, 2, 2))
        let ruleReference = ScopedReference(spaceID: metadata.spaceID, id: rule.id)
        // The override names terms A, but only terms B generates February 1.
        let stale = OccurrenceKey(
            rule: ruleReference, terms: ScopedReference(spaceID: metadata.spaceID, id: terms[0].id),
            slot: try day(2024, 2, 1))
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: entries, within: window,
            context: CalendarExpansionContext(overrides: [CalendarOverride(key: stale, skipped: true)]))
        let target = try #require(slots.first { $0.key.slot == stale.slot })
        #expect(target.state == .skipped)
        #expect(target.key.terms.id == terms[1].id)
        #expect(slots.filter { $0.state == .skipped }.count == 1)
    }

    @Test func overrideNamingAnUngeneratedSlotFailsAndDuplicatesAreRejected() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let spaceID = rule.metadata.spaceID
        let ruleReference = ScopedReference(spaceID: spaceID, id: rule.id)
        let termsReference = ScopedReference(spaceID: spaceID, id: entry.terms.id)
        func expand(_ overrides: [CalendarOverride]) throws -> [CalendarSlot] {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(overrides: overrides))
        }
        let outside = OccurrenceKey(rule: ruleReference, terms: termsReference, slot: try day(2024, 2, 1))
        #expect(throws: DomainValidationError.invalidValue("override nominal slot")) {
            try expand([CalendarOverride(key: outside, skipped: true)])
        }
        let inside = OccurrenceKey(rule: ruleReference, terms: termsReference, slot: try day(2024, 1, 2))
        let otherTerms = OccurrenceKey(
            rule: ruleReference, terms: ScopedReference(spaceID: spaceID, id: EntityID()), slot: inside.slot)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try expand([CalendarOverride(key: inside, skipped: true), CalendarOverride(key: otherTerms, dueDate: nil)])
        }
    }

    /// Monthly on the 15th over the first quarter of 2024; earlier occurrences sit on other days.
    func retroactiveMonthlyFixture() throws -> (RecurrenceRule, AnchoredRecurrenceTerms, FinancialDateRange) {
        let metadata = try metadata(SpaceID())
        let window = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 3, 31))
        let (rule, terms) = try rule(metadata: metadata, schedule: .monthly(every: 1, day: 15), ranges: [window])
        return (rule, AnchoredRecurrenceTerms(terms: terms[0], anchor: window.start), window)
    }

    @Test func processedOccurrenceOfARemovedSlotStaysVisible() throws {
        let (rule, entry, window) = try retroactiveMonthlyFixture()
        let spaceID = rule.metadata.spaceID
        let outcome = OccurrenceOutcome.prepared(
            obligation: ScopedReference(spaceID: spaceID, id: EntityID()),
            draft: ScopedReference(spaceID: spaceID, id: EntityID()))
        let orphan = try occurrence(rule: rule, slot: day(2024, 1, 31), terms: EntityID(), outcome: outcome)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(existing: [orphan]))
        #expect(
            slots.map(\.dueDate) == [
                try day(2024, 1, 15), try day(2024, 1, 31), try day(2024, 2, 15), try day(2024, 3, 15),
            ])
        let kept = slots[1]
        #expect(kept.key == orphan.key)
        #expect(kept.state == .existing(outcome))
        #expect(kept.instant == nil)
        #expect(kept.clockAdjustment == .none)
        #expect(kept.amountOverride == nil)
    }

    @Test func pendingAndFailedOrphansAreDropped() throws {
        let (rule, entry, window) = try retroactiveMonthlyFixture()
        let pending = try occurrence(rule: rule, slot: day(2024, 1, 31), outcome: .pending)
        let failed = try occurrence(
            rule: rule, slot: day(2024, 2, 29), terms: EntityID(), outcome: .failed(reason: "Save failed"))
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window,
            context: CalendarExpansionContext(existing: [pending, failed]))
        #expect(slots.map(\.dueDate) == [try day(2024, 1, 15), try day(2024, 2, 15), try day(2024, 3, 15)])
    }

    @Test func orphansCountTowardTheSlotLimitAndOutsideOrphansAreIgnored() throws {
        let (rule, entry, window) = try retroactiveMonthlyFixture()
        let orphan = try occurrence(rule: rule, slot: day(2024, 1, 31), outcome: .skipped)
        #expect(throws: DomainValidationError.outOfRange("calendar slot limit")) {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window,
                context: CalendarExpansionContext(existing: [orphan], maximumSlots: 3))
        }
        let exact = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window,
            context: CalendarExpansionContext(existing: [orphan], maximumSlots: 4))
        #expect(exact.count == 4)
        let outside = try occurrence(rule: rule, slot: day(2023, 12, 31), terms: EntityID(), outcome: .skipped)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window,
            context: CalendarExpansionContext(existing: [outside], maximumSlots: 3))
        #expect(slots.count == 3)
    }

    @Test func anchorMustNotFollowTheEffectiveStart() throws {
        let (rule, entry, window) = try januaryDaily(ruleState: .active, termsState: .active)
        let terms = entry.terms
        let start = window.start
        let accepted = try ObligationCalendar.expand(
            rule: rule, terms: [AnchoredRecurrenceTerms(terms: terms, anchor: start)], within: window)
        #expect(accepted.count == 3)
        let late = AnchoredRecurrenceTerms(terms: terms, anchor: try start.adding(days: 1))
        #expect(throws: DomainValidationError.outOfRange("recurrence anchor")) {
            try ObligationCalendar.expand(rule: rule, terms: [late], within: window)
        }
        let early = AnchoredRecurrenceTerms(terms: terms, anchor: try start.adding(days: -1))
        #expect(try ObligationCalendar.expand(rule: rule, terms: [early], within: window).count == 3)
    }

    @Test func habitScheduleRejectsAnAnchorAfterTheEffectiveStart() throws {
        let base = try FinancialEngineFixture()
        let end = try base.day.adding(days: 2)
        let terms = try RecurrenceTerms(
            metadata: base.metadata, effective: .init(start: base.day, end: end),
            settings: .init(schedule: .daily(every: 1), clock: .init(timeZoneIdentifier: "UTC")))
        let recurrence = try RecurrenceRule(
            metadata: base.metadata, name: "Daily", terms: [.init(spaceID: base.metadata.spaceID, id: terms.id)])
        let rule = try HabitRule(
            metadata: base.metadata, name: "Synthetic habit",
            recurrence: .init(spaceID: base.metadata.spaceID, id: recurrence.id),
            baselineCost: Money("5", currency: .usd))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: end, reportingCurrency: .usd)
        let read = HabitCalculationRead(
            source: try .init(context: context, ledger: base.book), rule: rule,
            schedule: .init(rule: recurrence, terms: [.init(terms: terms, anchor: try base.day.adding(days: 1))]),
            history: .init(period: try .init(start: base.day, end: end), occurrences: []))
        #expect(throws: DomainValidationError.outOfRange("recurrence anchor")) {
            try LifeCalculationEngine.habit(read, currentReadBasis: base.basis)
        }
    }
}
