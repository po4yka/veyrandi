import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRefundSplitOrderTests {
    private func refund(_ fixture: NativeRecordFixture, _ event: LedgerEvent, in book: LedgerBook) throws
        -> LedgerBook
    {
        let current = try fixture.current(event, in: book)
        let command = try NativePurchaseRefund.prepare(
            of: current, amount: fixture.eur("130.80"), on: fixture.day, read: fixture.base.read(book),
            stamp: (fixture.device, fixture.later))
        return try book.applying(command, at: fixture.later).book
    }

    private func split(_ fixture: NativeRecordFixture, _ event: LedgerEvent, in book: LedgerBook) throws -> LedgerBook {
        let command = try NativeRecordSplit.prepare(
            fixture.current(event, in: book),
            parts: [
                .init(amount: fixture.eur("100"), category: fixture.reference(fixture.food)),
                .init(amount: fixture.eur("30.80"), category: fixture.reference(fixture.home)),
            ], book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        return try book.applying(command, at: fixture.later).book
    }

    private func spent(_ fixture: NativeRecordFixture, in book: LedgerBook, _ category: VeyrandiCore.Category) throws
        -> Money?
    {
        let records = book.events.filter { $0.metadata.state.hasFinancialEffect }
        return try NativeTransactionTotals(records: records, category: fixture.reference(category)).lines.first?.expense
    }

    @Test func aRefundBeforeASplitGivesTheSameCategoryTotalsAsASplitBeforeARefund() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "130.80", category: fixture.food)
        let start = try fixture.book([event])

        let refundFirst = try split(fixture, event, in: refund(fixture, event, in: start))
        let splitFirst = try refund(fixture, event, in: split(fixture, event, in: start))

        let zero = try fixture.eur("0")
        #expect(try spent(fixture, in: splitFirst, fixture.food) == zero)
        #expect(try spent(fixture, in: splitFirst, fixture.home) == zero)
        #expect(try spent(fixture, in: refundFirst, fixture.food) == zero)
        #expect(try spent(fixture, in: refundFirst, fixture.home) == zero)
    }

    @Test func undoingTheSplitReturnsTheRefundToTheOneCategoryOfTheRecord() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "130.80", category: fixture.food)
        let split = try split(fixture, event, in: refund(fixture, event, in: fixture.book([event])))
        let undo = try NativeRecordSplit.undo(
            fixture.current(event, in: split), book: split, deviceID: fixture.device, operationID: UUID(),
            at: fixture.later)
        let book = try split.applying(undo, at: fixture.later).book

        #expect(try spent(fixture, in: book, fixture.food) == fixture.eur("0"))
        #expect(try spent(fixture, in: book, fixture.home) == nil)
    }

    @Test func twoSmallRefundsBeforeASplitShareTheCentsAsTheyDoAfterIt() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "1", category: fixture.food)
        func cent(_ book: LedgerBook) throws -> LedgerBook {
            let command = try NativePurchaseRefund.prepare(
                of: fixture.current(event, in: book), amount: fixture.eur("0.01"), on: fixture.day,
                read: fixture.base.read(book), stamp: (fixture.device, fixture.later))
            return try book.applying(command, at: fixture.later).book
        }
        func halves(_ book: LedgerBook) throws -> LedgerBook {
            let command = try NativeRecordSplit.prepare(
                fixture.current(event, in: book),
                parts: [
                    .init(amount: fixture.eur("0.50"), category: fixture.reference(fixture.food)),
                    .init(amount: fixture.eur("0.50"), category: fixture.reference(fixture.home)),
                ], book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
            return try book.applying(command, at: fixture.later).book
        }
        let start = try fixture.book([event])

        let refundFirst = try halves(cent(cent(start)))
        let splitFirst = try cent(cent(halves(start)))

        #expect(try spent(fixture, in: refundFirst, fixture.food) == spent(fixture, in: splitFirst, fixture.food))
        #expect(try spent(fixture, in: refundFirst, fixture.home) == spent(fixture, in: splitFirst, fixture.home))
        #expect(try spent(fixture, in: refundFirst, fixture.home) == fixture.eur("0.49"))
    }

    @Test func aRefundKeepsItsOwnCategoryWhenTheRecordHasNone() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        var book = try fixture.book([event])
        let refund = try NativePurchaseRefund.prepare(
            of: event, amount: fixture.eur("20"),
            parts: [.init(amount: fixture.eur("20"), category: fixture.reference(fixture.food))], on: fixture.day,
            read: fixture.base.read(book), stamp: (fixture.device, fixture.later))
        book = try book.applying(refund, at: fixture.later).book
        let split = try NativeRecordSplit.prepare(
            fixture.current(event, in: book),
            parts: [.init(amount: fixture.eur("35"), category: nil), .init(amount: fixture.eur("25"), category: nil)],
            book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        book = try book.applying(split, at: fixture.later).book

        #expect(try spent(fixture, in: book, fixture.food) == fixture.eur("-20"))
    }
}
