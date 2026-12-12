import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOccurrencePreviewTests {
    @Test func previewMatchesPostedScheduleAndPreservesPausesWhenEdited() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let day = try FinancialDate(year: 2026, month: 1, day: 31)
        var input = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Rent", amount: Money("40", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: 31), missingDay: .lastValidDay, start: day, timeZoneIdentifier: "UTC")
        let dates = try NativeOccurrenceCommands.previewSchedule(
            input, editing: false, in: book, today: day, at: fixture.instant)
        #expect(dates.map(\.day.day) == [31, 28, 31])
        #expect(book.planning.repeatingPayments.isEmpty)
        let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: fixture.device, instant: fixture.instant)
        let write = try NativeOccurrenceCommands.save(input, read: fixture.read(book), stamp: stamp)
        book = try book.applying(write.command, at: stamp.instant).book
        let window = try FinancialDateRange(start: day, end: day.adding(days: 65))
        let posted = try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: day)
        #expect(posted.map(\.dueDate) == dates.map(\.day))
        let later = NativeOccurrenceStamp(
            operationID: UUID(), deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(60))
        let march = try FinancialDate(year: 2026, month: 3, day: 31)
        let pause = try NativeOccurrenceCommands.pause(
            input.id, from: march, through: march, read: fixture.read(book), stamp: later)
        book = try book.applying(pause.command, at: later.instant).book
        input.missingDay = .skip
        let edited = try NativeOccurrenceCommands.previewSchedule(
            input, editing: true, in: book, today: day, at: later.instant)
        #expect(edited.map(\.day.month) == [1, 5, 7])
    }

    @Test func postponedAmountAndEditedEstimateKeepTheirSlotsWhenDueTogether() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let day = try FinancialDate(year: 2026, month: 10, day: 1)
        var input = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Rent", amount: Money("40", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay, start: day, timeZoneIdentifier: "UTC")
        let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: fixture.device, instant: fixture.instant)
        let write = try NativeOccurrenceCommands.save(input, read: fixture.read(book), stamp: stamp)
        book = try book.applying(write.command, at: stamp.instant).book
        let first = try #require(try NativeOccurrenceAgenda.occurrence(plan: input.id, slot: day, in: book, asOf: day))
        let next = try FinancialDate(year: 2026, month: 11, day: 1)
        let amount = try Money("42", currency: .eur)
        let later = NativeOccurrenceStamp(
            operationID: UUID(), deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(60))
        let changed = try NativeOccurrenceCommands.change(
            first, amount: amount, dueDate: next, read: fixture.read(book), stamp: later)
        book = try book.applying(changed.command, at: later.instant).book
        input.start = next
        input.amount = try Money("55", currency: .eur)
        input.isEstimate = true
        let preview = try NativeOccurrenceCommands.previewSchedule(
            input, editing: true, in: book, today: next, at: later.instant)
        #expect(preview.map(\.day.month) == [11, 11, 12])
        #expect(preview.prefix(2).map(\.id) == [day, next])
        #expect(preview.map(\.amount) == [amount, input.amount, input.amount])
        #expect(preview.map(\.estimated) == [false, true, true])
    }
}
