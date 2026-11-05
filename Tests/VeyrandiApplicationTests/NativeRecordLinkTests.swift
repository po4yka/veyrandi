import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A refund and its purchase, and a settlement and its deposit, move through Trash together.
struct NativeRecordLinkTests {
    private func refund(
        _ fixture: NativeRecordFixture, _ purchase: LedgerEvent, _ book: LedgerBook, _ amount: String,
        at instant: Date
    ) throws -> LedgerBook {
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur(amount), on: fixture.day, read: fixture.base.read(book),
            stamp: (fixture.device, instant))
        return try book.applying(command, at: instant).book
    }

    private func trash(
        _ fixture: NativeRecordFixture, _ events: [LedgerEvent], _ book: LedgerBook, at instant: Date
    ) throws -> LedgerBook {
        let command = try NativeRecordActions.trash(
            events.map(fixture.reference), book: book, deviceID: fixture.device, operationID: UUID(), at: instant)
        return try book.applying(command, at: instant).book
    }

    @Test func aRefundNamesItsPurchaseAndLimitsTheNextRefund() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60", category: fixture.food)
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        let linked = book.linkedRecords(of: purchase.id)
        #expect(linked.count == 1)
        #expect(linked.first?.content.annotations.settles?.id == purchase.id)
        #expect(try NativePurchaseRefund.remaining(of: purchase, in: book) == fixture.eur("40"))
        #expect(throws: DomainValidationError.invalidValue("refund amount or date")) {
            try NativePurchaseRefund.prepare(
                of: purchase, amount: fixture.eur("40.01"), on: fixture.day, read: fixture.base.read(book),
                stamp: (fixture.device, fixture.later))
        }
        #expect(NativePurchaseRefund.canRefund(purchase))
        #expect(!NativePurchaseRefund.canRefund(try #require(linked.first)))
    }

    @Test func trashMovesLinkedRefundsAndRestoreBringsThemBack() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("460"))
        let removed = try trash(fixture, [purchase], book, at: fixture.later.addingTimeInterval(1))
        #expect(removed.trash.count == 1)
        #expect(removed.trash.first?.priorEvents.count == 2)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: removed) == fixture.eur("500"))
        let group = try #require(removed.trash.first).group
        let instant = fixture.later.addingTimeInterval(2)
        let restore = try NativeRecordActions.restore(
            .init(spaceID: fixture.space, id: group.id), book: removed, deviceID: fixture.device,
            operationID: UUID(), at: instant)
        let restored = try removed.applying(restore, at: instant).book
        #expect(try fixture.balance(fixture.base.sourceUnit, in: restored) == fixture.eur("460"))
        #expect(restored.linkedRecords(of: purchase.id).count == 1)
    }

    @Test func aRefundCannotReturnWithoutItsPurchase() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        let child = try #require(book.linkedRecords(of: purchase.id).first)
        // The refund goes first, on its own. The purchase stays and stays whole.
        let first = try trash(fixture, [child], book, at: fixture.later.addingTimeInterval(1))
        #expect(try fixture.balance(fixture.base.sourceUnit, in: first) == fixture.eur("440"))
        #expect(first.trash.count == 1)
        let refundGroup = try #require(first.trash.first).group
        let second = try trash(fixture, [purchase], first, at: fixture.later.addingTimeInterval(2))
        #expect(second.trash.count == 2)
        // The earlier refund stays in its own group when the purchase moves.
        #expect(second.trash.allSatisfy { $0.priorEvents.count == 1 })
        #expect(throws: DomainValidationError.invalidState("linked record source")) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: refundGroup.id), book: second, deviceID: fixture.device,
                operationID: UUID(), at: fixture.later.addingTimeInterval(3))
        }
    }

    @Test func anOpenReturnReminderEndsWithALinkedRefund() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        var decisions = NativePurchaseBook()
        try NativePurchaseReviews.setReturnBy(fixture.day.adding(days: 5), for: purchase, in: &decisions)
        #expect(try NativePurchaseReviews.returnReminders(ledger: book, book: decisions, today: fixture.day).isEmpty)
    }

    @Test func metadataCorrectionKeepsTheLink() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        let child = try #require(book.linkedRecords(of: purchase.id).first)
        var input = NativeRecordMetadataInput(
            original: child, component: .init(spaceID: fixture.space, id: try #require(child.components.first).id))
        input.note = "Returned in store"
        let instant = fixture.later.addingTimeInterval(1)
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: instant)
        let after = try book.applying(command, at: instant).book
        #expect(after.linkedRecords(of: purchase.id).first?.content.note == "Returned in store")
    }
}
