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

    @Test func editKeepsThePartialBalanceUntilTheLastPayment() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let day = try FinancialDate(year: 2026, month: 10, day: 1)
        var input = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Rent", amount: Money("45", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay, start: day, timeZoneIdentifier: "UTC")
        func stamp(_ seconds: TimeInterval) -> NativeOccurrenceStamp {
            .init(operationID: UUID(), deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(seconds))
        }
        let saved = try NativeOccurrenceCommands.save(input, read: fixture.read(book), stamp: stamp(0))
        book = try book.applying(saved.command, at: stamp(0).instant).book
        let first = try #require(
            try NativeOccurrenceAgenda.occurrence(plan: input.id, slot: day, in: book, asOf: fixture.day))
        let early = try NativeOccurrenceCommands.record(
            first, amount: Money("15", currency: .eur), on: fixture.day, read: fixture.read(book), stamp: stamp(1))
        book = try book.applying(early.command, at: stamp(1).instant).book
        input.amount = try Money("55", currency: .eur)
        let preview = try NativeOccurrenceCommands.previewSchedule(
            input, editing: true, in: book, today: fixture.day, at: stamp(2).instant)
        let balance = try Money("30", currency: .eur)
        #expect(preview.map(\.day.month) == [10, 11, 12])
        #expect(preview.map(\.amount) == [balance, input.amount, input.amount])
        let edit = try NativeOccurrenceCommands.saveThisAndLater(input, read: fixture.read(book), stamp: stamp(2))
        book = try book.applying(edit.command, at: stamp(2).instant).book
        let posted = try NativeOccurrenceAgenda.occurrences(
            in: book, window: .init(start: day, end: day.adding(days: 90)), asOf: fixture.day)
        #expect(posted.map(\.dueDate) == preview.map(\.day))
        #expect(posted.map(\.remaining) == preview.compactMap(\.amount))
        let remainder = try NativeOccurrenceCommands.record(
            #require(posted.first), amount: balance, on: fixture.day, read: fixture.read(book), stamp: stamp(3))
        book = try book.applying(remainder.command, at: stamp(3).instant).book
        let settled = try NativeOccurrenceCommands.previewSchedule(
            input, editing: true, in: book, today: fixture.day, at: stamp(4).instant)
        #expect(settled.map(\.day.month) == [11, 12, 1])
        #expect(settled.allSatisfy { $0.amount == input.amount })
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
