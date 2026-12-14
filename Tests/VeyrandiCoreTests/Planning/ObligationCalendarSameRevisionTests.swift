import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Obligation calendar record revisions")
struct ObligationCalendarSameRevisionTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test func termsAtTheSameRevisionExpandAsOneCalendar() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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

}
