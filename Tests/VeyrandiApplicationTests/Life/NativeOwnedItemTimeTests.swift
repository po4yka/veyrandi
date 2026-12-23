import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOwnedItemTimeTests {
    private let fixture: NativeRecordFixture
    private let purchase: LedgerEvent
    private let item: NativeOwnedItem
    private let lifeTime: NativeLifeTime

    init() throws {
        fixture = try NativeRecordFixture()
        purchase = try fixture.event(.expense, "600")
        item = NativeOwnedItem(
            name: "Bicycle", purchase: .init(event: purchase.id, component: purchase.components[0].id),
            createdAt: fixture.base.instant)
        lifeTime = try #require(
            NativeLifeTime(settings: .init(payPerHour: fixture.eur("10")), jobs: [], rates: nil))
    }

    private func time(
        _ item: NativeOwnedItem, after days: Int, in book: LedgerBook? = nil
    ) throws -> NativeOwnedItemTime? {
        try NativeOwnedItemTime.make(
            item, ledger: book ?? fixture.book([purchase]), today: fixture.day.adding(days: days), lifeTime: lifeTime)
    }

    private func refunded(_ amount: String) throws -> LedgerBook {
        let book = try fixture.book([purchase])
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur(amount), on: fixture.day, read: fixture.base.read(book),
            stamp: (fixture.device, fixture.later))
        return try book.applying(command, at: fixture.later).book
    }

    private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }

    @Test func theTimeOfThePriceIsDividedByTheDaysOfTheItem() throws {
        let first = try #require(try time(item, after: 0))
        #expect(first.hours == (try hours("60")) && first.days == 1 && first.today == first.hours)
        let later = try #require(try time(item, after: 29))
        #expect(later.days == 30 && !later.ended)
        #expect(later.today == (try hours("2")))
        #expect(later.hours(onDay: 60) == (try hours("1")))
    }

    @Test func theDayOfAcquisitionStartsTheCountAndTheLastDayStopsIt() throws {
        var item = item
        item.acquired = try fixture.day.adding(days: 10)
        #expect(try time(item, after: 9) == nil)
        #expect(try time(item, after: 10)?.days == 1)
        item.lastDay = try fixture.day.adding(days: 19)
        #expect(try time(item, after: 15)?.ended == false)
        let ended = try #require(try time(item, after: 400))
        #expect(ended.days == 10 && ended.ended)
        #expect(ended.today == (try hours("6")))
    }

    @Test func aRefundLowersTheTimeAndAFullRefundRemovesIt() throws {
        let part = try #require(try time(item, after: 0, in: refunded("200")))
        #expect(part.hours == (try hours("40")))
        #expect(part.amount == (try fixture.eur("400")))
        #expect(try time(item, after: 0, in: refunded("600")) == nil)
    }

    @Test func anItemWithoutAPurchaseHasNoTime() throws {
        var item = item
        item.purchase = nil
        #expect(try time(item, after: 3) == nil)
    }

    @Test func aPurchaseAfterTodayHasNoTime() throws {
        var item = item
        item.acquired = try fixture.day.adding(days: -20)
        #expect(try time(item, after: -1) == nil)
        #expect(try time(item, after: 0)?.days == 21)
    }

    @Test func aLastDayBeforeThePurchaseIsReported() throws {
        var item = item
        let book = try fixture.book([purchase])
        item.lastDay = fixture.day
        #expect(!NativeOwnedItems.endsBeforePurchase(item, ledger: book))
        item.lastDay = try fixture.day.adding(days: -1)
        #expect(NativeOwnedItems.endsBeforePurchase(item, ledger: book))
        #expect(try time(item, after: 3) == nil)
        item.acquired = try fixture.day.adding(days: -9)
        #expect(!NativeOwnedItems.endsBeforePurchase(item, ledger: book))
    }

    @Test func theLastDayIsNotBeforeTheDayOfAcquisitionAndEndsTheReminder() throws {
        var item = item
        item.acquired = fixture.day
        item.lastDay = try fixture.day.adding(days: -1)
        #expect(throws: DomainValidationError.self) { try NativeLifeBook(ownedItems: [item]).validate() }
        item.lastDay = nil
        item.warranty = .init(
            starts: fixture.day, expires: try fixture.day.adding(days: 30), conditions: "Store terms",
            reminderDaysBefore: 3)
        #expect(
            try NativeOwnedItems.reminderRequests(NativeLifeBook(ownedItems: [item]), today: fixture.day).count == 1)
        item.lastDay = try fixture.day.adding(days: 5)
        let book = NativeLifeBook(ownedItems: [item])
        try book.validate()
        #expect(try NativeOwnedItems.reminderRequests(book, today: fixture.day).isEmpty)
    }
}
