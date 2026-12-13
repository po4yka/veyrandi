import Foundation
import Testing

@testable import VeyrandiCore

struct LedgerIndexedExpenseTests {
    private let fixture: LedgerExecutionFixture
    private var space: SpaceID { fixture.book.spaceID }
    private var ledger: LedgerFixture { fixture.ledger }

    init() throws { fixture = try LedgerExecutionFixture() }

    private func command(_ event: LedgerEvent, replacing old: LedgerEvent? = nil) throws -> LedgerCommand {
        let expected: [ExpectedLedgerRevision] =
            old.map {
                [.init(target: .event(.init(spaceID: space, id: $0.id)), revision: $0.metadata.revision)]
            } ?? []
        return try LedgerCommand(
            identity: .init(payloadDigest: UUID().uuidString, expectedRevisions: expected),
            operations: [.event(event)], authorDeviceID: UUID(), detailedHistory: true)
    }

    private func compare(_ book: LedgerBook, _ command: LedgerCommand) throws -> LedgerBook {
        let actual = try book.applying(command, at: fixture.instant)
        let full = try book.applying(command, at: fixture.instant, validateCompleteBook: true)
        #expect(actual == full)
        #expect(actual.book.accepted(command))
        let retry = try actual.book.applying(command, at: fixture.instant.addingTimeInterval(1))
        #expect(retry.replayed && retry.result == full.result && retry.book == full.book)
        return actual.book
    }

    private func reschedule(_ event: LedgerEvent, by days: Int) throws -> LedgerEvent {
        try .init(
            id: event.id, metadata: event.metadata,
            dates: .init(financialDate: fixture.day.adding(days: days), recordedAt: fixture.instant),
            content: event.content)
    }

    @Test func changesAcrossTwoPagesPreserveEarlierReadsAndRecentOrder() throws {
        let events = try (0..<128).map { try ledger.expense(String($0 + 1), date: fixture.day) }
        let base = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: events)
        let added = try ledger.expense("129", date: fixture.day)
        let appended = try compare(base, command(added))
        let extended = try compare(appended, command(ledger.expense("130", date: fixture.day)))
        let last = extended.eventRows[127]
        let first = extended.eventRows[128]
        let future = try compare(extended, command(reschedule(last, by: 1), replacing: last))
        let past = try compare(future, command(reschedule(first, by: -1), replacing: first))
        let moved = try compare(past, command(reschedule(past.eventRows[129], by: 0), replacing: past.eventRows[129]))
        #expect(base.events == events && appended.events.count == 129)
        #expect(extended.eventRows[127] == last && extended.eventRows[128] == first)
        #expect(moved.eventRows[127].id == last.id && moved.eventRows[128].id == first.id)
        #expect(moved.revisions.last?.detailedChange != nil)
        let tied = events.dropLast().map(\.id).sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
        let current = [moved.events[129].id] + tied + [first.id]
        #expect(moved.recentEvents(asOf: fixture.day).map(\.id) == current)
        #expect(try moved.recentEvents(asOf: fixture.day.adding(days: 1)).map(\.id) == [last.id] + current)
        #expect(try moved.recentEvents(asOf: fixture.day.adding(days: -2)).map(\.id).isEmpty)
        let period = try FinancialDateRange(start: fixture.day, end: fixture.day)
        #expect(moved.events(in: period).map(\.id) == Array(current.dropLast()))
    }

    @Test func changingTheLastExpenseAccountKeepsItsZeroOpening() throws {
        let account = try Account(metadata: ledger.metadata, name: "Other account", type: .bank)
        let unit = try AccountUnit(
            metadata: ledger.metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("0", currency: .eur), date: fixture.day)
        let original = try ledger.expense("15", date: fixture.day)
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account, account], units: [ledger.unit, unit],
            openings: [opening], events: [original])
        let amount = try Money("22", currency: .eur)
        let part = try EventComponent(
            id: original.components[0].id, metadata: ledger.metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            id: original.movements[0].id, metadata: ledger.metadata, component: original.movements[0].component,
            unit: unit, amount: amount.negated())
        let moved = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(components: [part], movements: [movement]))
        let updated = try compare(book, command(moved, replacing: original))
        #expect(try updated.balance(for: opening.accountUnit, asOf: fixture.day).basis == .anchored(opening.amount))
    }

    @Test func aSplitCanMoveOnlyAfterItsOldAssignmentIsRemoved() throws {
        let category = try VeyrandiCore.Category(metadata: ledger.metadata, name: "Meals", color: .groceries)
        let original = try ledger.expense("3", date: fixture.day)
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [original],
            catalog: .init(categories: [category]))
        let splitID = EntityID<ClassificationSplit>()
        func classified(_ event: LedgerEvent) throws -> LedgerEvent {
            let split = try ClassificationSplit(
                id: splitID, metadata: ledger.metadata, component: event.movements[0].component,
                amount: event.components[0].amount, category: .init(spaceID: space, id: category.id))
            return try .init(
                id: event.id, metadata: event.metadata, dates: event.dates,
                content: .init(components: event.components, movements: event.movements, classifications: [split]))
        }
        let added = try ledger.expense("4", date: fixture.day)
        let accepted = try compare(book, command(classified(added)))
        let duplicate = try command(classified(original), replacing: original)
        for full in [false, true] {
            #expect(throws: DomainValidationError.duplicateIdentity) {
                try accepted.applying(duplicate, at: fixture.instant, validateCompleteBook: full)
            }
        }
        let released = try compare(accepted, command(added, replacing: accepted.events[1]))
        let moved = try compare(released, duplicate)
        #expect(moved.events[0].content.classifications.first?.id == splitID)
        #expect(moved.events[1].content.classifications.isEmpty)
    }

    @Test func aLinkedPurchaseCannotMoveAfterItsRefund() throws {
        let purchase = try ledger.expense("10", date: fixture.day)
        let amount = try Money("2", currency: .eur)
        let part = try EventComponent(metadata: ledger.metadata, purpose: .refund, amount: amount)
        let movement = try AccountMovement(
            metadata: ledger.metadata, component: .init(spaceID: space, id: part.id), unit: ledger.unit, amount: amount)
        let allocation = try RefundAllocation(
            refund: movement.component, purchase: purchase.movements[0].component, amount: amount,
            coverageBasis: .init(purchaseMoney: amount))
        let link = try RefundLink(metadata: ledger.metadata, allocation: allocation, received: amount)
        let refund = try LedgerEvent(
            metadata: ledger.metadata, dates: purchase.dates,
            content: .init(components: [part], movements: [movement], annotations: .init(refundLinks: [link])))
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [purchase, refund])
        let edit = try command(reschedule(purchase, by: 1), replacing: purchase)
        for full in [false, true] {
            #expect(throws: DomainValidationError.invalidValue("refund date")) {
                try book.applying(edit, at: fixture.instant, validateCompleteBook: full)
            }
        }
        #expect(book.refunds(of: purchase.id, component: purchase.components[0].id, earlier: [refund.id]) == [refund])
        #expect(!book.accepted(edit))
    }
}
