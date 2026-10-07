import Foundation
import Testing
import VeyrandiCore

@Suite("Obligation calendar execution")
struct ObligationCalendarTests {
    typealias Fixture = (RecurrenceRule, AnchoredRecurrenceTerms, FinancialDateRange)
    func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    func fixture(schedule: RecurrenceSchedule, missing: MissingDayPolicy = .lastValidDay) throws -> Fixture {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let window = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 3, 31))
        let settings = try RecurrenceSettings(
            schedule: schedule, clock: ScheduleClock(timeZoneIdentifier: "UTC"), missingDay: missing)
        let terms = try RecurrenceTerms(metadata: metadata, effective: window, settings: settings)
        let reference = ScopedReference<RecurrenceTerms>(spaceID: metadata.spaceID, id: terms.id)
        let rule = try RecurrenceRule(metadata: metadata, name: "Bill", terms: [reference])
        return (rule, AnchoredRecurrenceTerms(terms: terms, anchor: terms.effective.start), window)
    }

    @Test func monthlyPhaseRetainsNominalDay() throws {
        let (rule, terms, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let slots = try ObligationCalendar.expand(rule: rule, terms: [terms], within: window)
        #expect(slots.map(\.dueDate) == [try day(2024, 1, 31), try day(2024, 2, 29), try day(2024, 3, 31)])
        #expect(slots.allSatisfy { $0.instant == nil })
    }
    @Test func schedulesUseStableAnchorAndISOWeekdays() throws {
        let (rule, terms, _) = try fixture(schedule: .daily(every: 3))
        let window = try FinancialDateRange(start: day(2024, 1, 4), end: day(2024, 1, 10))
        let slots = try ObligationCalendar.expand(rule: rule, terms: [terms], within: window)
        #expect(slots.map(\.dueDate) == [try day(2024, 1, 4), try day(2024, 1, 7), try day(2024, 1, 10)])
        let (weekly, weeklyTerms, _) = try fixture(schedule: .weekly(every: 2, weekdays: [1, 5]))
        let week = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 15))
        let weekdays = try ObligationCalendar.expand(rule: weekly, terms: [weeklyTerms], within: week)
        #expect(weekdays.map(\.dueDate) == [try day(2024, 1, 1), try day(2024, 1, 5), try day(2024, 1, 15)])
        let (annual, annualTerms, _) = try fixture(schedule: .yearly(every: 1, month: 2, day: 29))
        #expect(try ObligationCalendar.expand(rule: annual, terms: [annualTerms], within: week).isEmpty)
    }

    @Test func pauseOverrideAndEconomicReplay() throws {
        let (rule, entry, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let pause = try FinancialDateRange(start: day(2024, 2, 1), end: day(2024, 2, 29))
        let term = try RecurrenceTerms(
            id: entry.terms.id, metadata: entry.terms.metadata, effective: window,
            settings: entry.terms.settings, pauses: [pause])
        let ref = ScopedReference<RecurrenceRule>(spaceID: rule.metadata.spaceID, id: rule.id)
        let ownTerms = ScopedReference<RecurrenceTerms>(spaceID: rule.metadata.spaceID, id: entry.terms.id)
        let otherTerms = ScopedReference<RecurrenceTerms>(spaceID: rule.metadata.spaceID, id: EntityID())
        let key = OccurrenceKey(rule: ref, terms: otherTerms, slot: try day(2024, 1, 31))
        let existing = try Occurrence(metadata: rule.metadata, key: key, outcome: .skipped)
        let march = OccurrenceKey(rule: ref, terms: ownTerms, slot: try day(2024, 3, 31))
        let adjustment = CalendarOverride(key: march, dueDate: try day(2024, 4, 2))
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: window,
            context: CalendarExpansionContext(existing: [existing], overrides: [adjustment]))
        #expect(slots[0].state == .existing(.skipped))
        #expect(slots[1].state == .paused)
        #expect(slots[2].key.slot == (try day(2024, 3, 31)))
        #expect(slots[2].dueDate == (try day(2024, 4, 2)))
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(maximumSlots: 2))
        }
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(rule: rule, terms: [entry, entry], within: window)
        }
    }

    @Test func localClockResolvesGapAndEarlierFold() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        for (date, hour, minute, expectedHour, adjustment) in [
            (try day(2024, 3, 10), 2, 30, 3, CalendarClockAdjustment.missingTime),
            (try day(2024, 11, 3), 1, 30, 1, CalendarClockAdjustment.repeatedTime),
        ] {
            let range = try FinancialDateRange(start: date, end: date)
            let settings = try RecurrenceSettings(
                schedule: .daily(every: 1),
                clock: ScheduleClock(timeZoneIdentifier: "America/New_York", hour: hour, minute: minute))
            let term = try RecurrenceTerms(metadata: metadata, effective: range, settings: settings)
            let reference = ScopedReference<RecurrenceTerms>(spaceID: metadata.spaceID, id: term.id)
            let rule = try RecurrenceRule(metadata: metadata, name: "DST", terms: [reference])
            let slots = try ObligationCalendar.expand(
                rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: range)
            let instant = try #require(slots.first?.instant)
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
            #expect(calendar.component(.hour, from: instant) == expectedHour)
            #expect(slots.first?.clockAdjustment == adjustment)
            if adjustment == .missingTime {
                #expect(calendar.component(.minute, from: instant) == 0)
            } else {
                #expect(calendar.timeZone.secondsFromGMT(for: instant) == -14400)
            }
        }
    }

    @Test func partialSettlementHasOverdueResidual() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let currency = try Currency(code: "USD", minorUnits: 2)
        let terms = try ObligationTerms(
            direction: .payable, due: Money(ExactDecimal("900"), currency: currency), dueDate: day(2024, 1, 1))
        let obligation = try Obligation(metadata: metadata, terms: terms)
        let component = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: EntityID())
        let payment = try Money(ExactDecimal("300"), currency: currency)
        let coverage = try PaidCoverage(
            metadata: metadata, obligation: ScopedReference(spaceID: metadata.spaceID, id: obligation.id),
            actualComponent: component, amounts: CoverageAmounts(obligationMoney: payment, actualMoney: payment))
        let result = try ObligationCalendar.status(
            obligation: obligation, coverage: [coverage],
            actuals: CalendarActuals(available: [component: payment], dates: [component: try day(2024, 1, 1)]),
            asOf: day(2024, 1, 2))
        #expect(result.remaining.amount.canonicalString == "600")
        #expect(result.paid == payment)
        #expect(result.overdue == result.remaining)
        #expect(result.status == .partial)
    }

    @Test func settlementsAndActualCapsAreChecked() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let obligation = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(direction: .payable, due: Money("100", currency: .eur), dueDate: day(2024, 1, 1)))
        let cancelled = try Money("25", currency: .eur)
        let waived = try Money("75", currency: .eur)
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none,
            settlement: ObligationSettlement(waived: waived, cancelled: cancelled), asOf: day(2024, 1, 1))
        #expect(item.remaining.amount.isZero)
        #expect(item.status == .settled)
        #expect(item.waived == waived)
        #expect(item.cancelled == cancelled)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [], actuals: .none,
                settlement: ObligationSettlement(disputed: Money("101", currency: .eur)), asOf: day(2024, 1, 2))
        }
        let actual = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: EntityID())
        let amounts = try CoverageAmounts(
            obligationMoney: Money("60", currency: .eur), actualMoney: Money("60", currency: .eur))
        let first = try PaidCoverage(
            metadata: metadata, obligation: ScopedReference(spaceID: metadata.spaceID, id: obligation.id),
            actualComponent: actual, amounts: amounts)
        let second = try PaidCoverage(
            metadata: metadata, obligation: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            actualComponent: actual, amounts: amounts)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [first, second],

                actuals: CalendarActuals(
                    available: [actual: Money("100", currency: .eur)], dates: [actual: try day(2024, 1, 1)]),
                asOf: day(2024, 1, 2))
        }
    }

    @Test func preparationReturnsReviewDraftAndStableReplay() throws {
        let (rule, entry, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        let due = try Money("60", currency: .eur)
        let terms = try ObligationTerms(direction: .payable, due: due, dueDate: slot.dueDate)
        let candidate = DraftCandidate(
            purpose: .expense, amount: due, dates: try DateRoles(financialDate: slot.dueDate))
        let identities = CalendarPreparationIDs(occurrence: EntityID(), obligation: EntityID(), draft: EntityID())
        let request = CalendarPreparationRequest(
            slot: slot, terms: terms, metadata: rule.metadata, candidate: candidate, identities: identities)
        let result = try ObligationCalendar.prepare(request, existing: [])
        guard case .prepared(let occurrence, let obligation, let draft) = result else {
            Issue.record("Expected prepared intent")
            return
        }
        #expect(obligation.id == identities.obligation)
        #expect(draft.id == identities.draft)
        #expect(draft.state == .editing)
        #expect(
            occurrence.outcome
                == .prepared(
                    obligation: ScopedReference(spaceID: rule.metadata.spaceID, id: obligation.id),
                    draft: ScopedReference(spaceID: rule.metadata.spaceID, id: draft.id)))
        let replay = try ObligationCalendar.prepare(
            request, existing: [occurrence])
        #expect(replay == .existing(occurrence))
    }

    @Test func pendingRetryAndLifecycleDoNotInventPayments() throws {
        let (rule, entry, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let slot = try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: window).first)
        let due = try Money("60", currency: .eur)
        let terms = try ObligationTerms(direction: .payable, due: due, dueDate: slot.dueDate)
        let candidate = DraftCandidate(
            purpose: .expense, amount: due, dates: try DateRoles(financialDate: slot.dueDate))
        let ids = CalendarPreparationIDs(occurrence: EntityID(), obligation: EntityID(), draft: EntityID())
        let pending = try Occurrence(metadata: rule.metadata, key: slot.key)
        let request = CalendarPreparationRequest(
            slot: slot, terms: terms, metadata: rule.metadata, candidate: candidate, identities: ids,
            expectedOccurrenceRevision: pending.metadata.revision)
        let result = try ObligationCalendar.prepare(request, existing: [pending])
        guard case .prepared(let occurrence, _, _) = result else {
            Issue.record("Pending occurrence must prepare")
            return
        }
        #expect(occurrence.id == pending.id)
        #expect(occurrence.metadata.revision == Revision(1))
        let trashed = try RecordMetadata(
            spaceID: rule.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        let obligation = try Obligation(metadata: trashed, terms: terms)
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none, asOf: slot.dueDate)
        #expect(item.status == .inactive)
        #expect(item.remaining.amount.isZero)
    }

    @Test func summaryKeepsDirectionsAndCurrenciesSeparate() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let date = try day(2024, 1, 1)
        var items: [ObligationCalendarItem] = []
        for (direction, amount) in [(ObligationDirection.payable, "60"), (.receivable, "20")] {
            let obligation = try Obligation(
                metadata: metadata,
                terms: ObligationTerms(direction: direction, due: Money(amount, currency: .eur), dueDate: date))
            items.append(
                try ObligationCalendar.status(obligation: obligation, coverage: [], actuals: .none, asOf: date))
        }
        let window = try FinancialDateRange(start: date, end: date)
        let summary = try ObligationCalendar.summarize(items: items.reversed(), within: window)
        #expect(summary.count == 1)
        let total = try #require(summary.first?.totals.first)
        #expect(total.payable == (try Money("60", currency: .eur)))
        #expect(total.receivable == (try Money("20", currency: .eur)))
        #expect(total.overduePayable.amount.isZero)
        #expect(try ObligationCalendar.summarize(items: items, within: window) == summary)
    }

    @Test func acceptedAmountOverrideSurvivesSlotPreparation() throws {
        let (rule, entry, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
            terms: ScopedReference(spaceID: rule.metadata.spaceID, id: entry.terms.id), slot: try day(2024, 1, 31))
        let amount = try Money("65", currency: .eur)
        let override = CalendarOverride(key: key, amount: amount)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(overrides: [override]))
        #expect(slots.first?.amountOverride == amount)
    }

    @Test func largeStrideSeekFailsWithoutIntegerTrap() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let effective = try FinancialDateRange(start: day(2024, 1, 1), end: day(2026, 12, 31))
        let window = try FinancialDateRange(start: day(2025, 1, 1), end: day(2026, 12, 31))
        let settings = try RecurrenceSettings(
            schedule: .monthly(every: Int.max, day: 31), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let term = try RecurrenceTerms(metadata: metadata, effective: effective, settings: settings)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Stride", terms: [ScopedReference(spaceID: metadata.spaceID, id: term.id)])
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: window)
        }
    }

    @Test func pausedPendingSlotCannotPrepareAndUnknownOverrideFails() throws {
        let (rule, entry, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let term = try RecurrenceTerms(
            id: entry.terms.id, metadata: entry.terms.metadata, effective: window, settings: entry.terms.settings,
            pauses: [window])
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
            terms: ScopedReference(spaceID: rule.metadata.spaceID, id: entry.terms.id), slot: try day(2024, 1, 31))
        let pending = try Occurrence(metadata: rule.metadata, key: key)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: window,
            context: CalendarExpansionContext(existing: [pending]))
        #expect(slots.first?.state == .paused)
        let unknown = OccurrenceKey(
            rule: key.rule, terms: ScopedReference(spaceID: rule.metadata.spaceID, id: EntityID()), slot: key.slot)
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window,
                context: CalendarExpansionContext(overrides: [CalendarOverride(key: unknown, skipped: true)]))
        }
    }

    @Test func capturedPendingRequiresResolvedOccurrenceAndInactiveChecksScope() throws {
        let (rule, entry, window) = try fixture(schedule: .monthly(every: 1, day: 31))
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
            terms: ScopedReference(spaceID: rule.metadata.spaceID, id: entry.terms.id), slot: try day(2024, 1, 31))
        let pending = try Occurrence(metadata: rule.metadata, key: key)
        let slot = try #require(
            ObligationCalendar.expand(
                rule: rule, terms: [entry], within: window, context: CalendarExpansionContext(existing: [pending])
            ).first)
        let due = try Money("60", currency: .eur)
        let terms = try ObligationTerms(direction: .payable, due: due, dueDate: slot.dueDate)
        let candidate = DraftCandidate(
            purpose: .expense, amount: due, dates: try DateRoles(financialDate: slot.dueDate))
        let request = CalendarPreparationRequest(
            slot: slot, terms: terms, metadata: rule.metadata, candidate: candidate,
            identities: CalendarPreparationIDs(occurrence: EntityID(), obligation: EntityID(), draft: EntityID()))
        #expect(throws: DomainValidationError.self) { try ObligationCalendar.prepare(request, existing: []) }
        let trashed = try RecordMetadata(
            spaceID: rule.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        let obligation = try Obligation(metadata: trashed, terms: terms)
        let foreign = ScopedReference<EventComponent>(spaceID: SpaceID(), id: EntityID())
        #expect(throws: DomainValidationError.self) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [],
                actuals: CalendarActuals(available: [foreign: due], dates: [:]),
                asOf: slot.dueDate)
        }
    }

    @Test func missingWholeLocalDayMovesToFirstValidInstant() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let date = try day(2011, 12, 30)
        let range = try FinancialDateRange(start: date, end: date)
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: "Pacific/Apia", hour: 2, minute: 30))
        let term = try RecurrenceTerms(metadata: metadata, effective: range, settings: settings)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Missing civil day",
            terms: [ScopedReference(spaceID: metadata.spaceID, id: term.id)])
        let slot = try #require(
            ObligationCalendar.expand(
                rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: term.effective.start)], within: range
            ).first)
        let instant = try #require(slot.instant)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Pacific/Apia"))
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: instant)
        #expect(parts.year == 2011 && parts.month == 12 && parts.day == 31)
        #expect(parts.hour == 0 && parts.minute == 0)
        #expect(slot.key.slot == date)
        #expect(slot.clockAdjustment == .missingTime)
    }

}
