import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Obligation calendar clock")
struct ObligationCalendarClockTests {
    let fixture = ObligationCalendarLifecycleTests()

    func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    /// One daily timed rule over `range`, with optional pauses.
    func timedRule(
        range: FinancialDateRange, zone: String, hour: Int, minute: Int, pauses: [FinancialDateRange] = []
    ) throws -> (RecurrenceRule, AnchoredRecurrenceTerms) {
        let metadata = try fixture.metadata(SpaceID())
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: zone, hour: hour, minute: minute))
        let terms = try RecurrenceTerms(metadata: metadata, effective: range, settings: settings, pauses: pauses)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Timed", terms: [ScopedReference(spaceID: metadata.spaceID, id: terms.id)])
        return (rule, AnchoredRecurrenceTerms(terms: terms, anchor: range.start))
    }

    /// The single slot of a timed daily rule on `date`.
    func slot(date: FinancialDate, zone: String, hour: Int, minute: Int) throws -> CalendarSlot {
        let range = try FinancialDateRange(start: date, end: date)
        let (rule, entry) = try timedRule(range: range, zone: zone, hour: hour, minute: minute)
        return try #require(ObligationCalendar.expand(rule: rule, terms: [entry], within: range).first)
    }

    @Test func instantIsResolvedOnlyForSlotsThatCanBePrepared() throws {
        let range = try FinancialDateRange(start: day(2024, 1, 1), end: day(2024, 1, 6))
        let pause = try FinancialDateRange(start: day(2024, 1, 2), end: day(2024, 1, 2))
        let (rule, entry) = try timedRule(range: range, zone: "UTC", hour: 9, minute: 0, pauses: [pause])
        let ref = ScopedReference<RecurrenceRule>(spaceID: rule.metadata.spaceID, id: rule.id)
        let skip = CalendarOverride(
            key: OccurrenceKey(
                rule: ref, terms: ScopedReference(spaceID: rule.metadata.spaceID, id: entry.terms.id),
                slot: try day(2024, 1, 3)), skipped: true)
        let existing = [
            try fixture.occurrence(rule: rule, slot: day(2024, 1, 4), outcome: .skipped),
            try fixture.occurrence(rule: rule, slot: day(2024, 1, 5), terms: EntityID(), outcome: .pending),
            try fixture.occurrence(
                rule: rule, slot: day(2024, 1, 6), terms: EntityID(), outcome: .failed(reason: "Save failed")),
        ]
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: range,
            context: CalendarExpansionContext(existing: existing, overrides: [skip]))
        #expect(
            slots.map(\.state) == [
                .planned, .paused, .skipped, .existing(.skipped), .existing(.pending),
                .existing(.failed(reason: "Save failed")),
            ])
        #expect(slots.map { $0.instant != nil } == [true, false, false, false, true, true])
        #expect(slots.allSatisfy { $0.clockAdjustment == .none })
    }

    @Test(.timeLimit(.minutes(1))) func largeTimedExpansionResolvesEveryPreparableSlot() throws {
        let range = try FinancialDateRange(start: day(1970, 1, 1), end: day(2024, 10, 3))
        let (rule, entry) = try timedRule(range: range, zone: "America/New_York", hour: 9, minute: 30)
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [entry], within: range, context: CalendarExpansionContext(maximumSlots: 100000))
        #expect(slots.count == 20_000)
        #expect(slots.allSatisfy { $0.instant != nil })
    }

    func expect(
        _ date: FinancialDate, zone: String, hour: Int, minute: Int, instant: TimeInterval,
        adjustment: CalendarClockAdjustment = .none, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let resolved = try slot(date: date, zone: zone, hour: hour, minute: minute)
        #expect(resolved.dueDate == date, sourceLocation: sourceLocation)
        #expect(resolved.instant?.timeIntervalSince1970 == instant, sourceLocation: sourceLocation)
        #expect(resolved.clockAdjustment == adjustment, sourceLocation: sourceLocation)
    }

    @Test func instantsUseProlepticGregorianDaysAcrossTheJulianCutover() throws {
        try expect(day(1582, 10, 10), zone: "UTC", hour: 9, minute: 0, instant: -12_219_692_400)
        try expect(day(1582, 10, 5), zone: "UTC", hour: 9, minute: 0, instant: -12_219_692_400 - 5 * 86400)
        try expect(day(1582, 10, 20), zone: "UTC", hour: 9, minute: 0, instant: -12_219_692_400 + 10 * 86400)
        try expect(day(1500, 3, 1), zone: "UTC", hour: 9, minute: 0, instant: -14_826_639_600)
    }

    @Test func zonesWithSubMinuteOffsetsResolveToTheirLocalMeanOffset() throws {
        try expect(day(1950, 3, 15), zone: "Africa/Monrovia", hour: 2, minute: 30, instant: -624_833_130)
        try expect(day(1950, 3, 15), zone: "Africa/Monrovia", hour: 12, minute: 0, instant: -624_798_930)
        try expect(day(1900, 1, 1), zone: "Europe/Lisbon", hour: 0, minute: 30, instant: -2_208_984_795)
        try expect(day(2024, 3, 15), zone: "Africa/Monrovia", hour: 12, minute: 0, instant: 1_710_504_000)
    }

    @Test func gapsMoveToTheFirstValidInstantAndFoldsTakeTheEarlierOne() throws {
        try expect(
            day(2024, 3, 10), zone: "America/New_York", hour: 2, minute: 30, instant: 1_710_054_000,
            adjustment: .missingTime)
        try expect(
            day(2011, 12, 30), zone: "Pacific/Apia", hour: 9, minute: 0, instant: 1_325_239_200,
            adjustment: .missingTime)
        try expect(
            day(2024, 11, 3), zone: "America/New_York", hour: 1, minute: 30, instant: 1_730_611_800,
            adjustment: .repeatedTime)
    }
}
