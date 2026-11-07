import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger detailed history")
struct LedgerDetailedHistoryTests {
    let fixture: LedgerExecutionFixture
    let reason = "Synthetic correction"

    init() throws { fixture = try LedgerExecutionFixture() }

    private func edit(
        _ book: LedgerBook, label: String, target: LedgerEntityReference, operation: LedgerCommandOperation
    ) throws -> LedgerBook {
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: label, expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [operation], authorDeviceID: UUID(), detailedHistory: true, reason: reason)
        return try book.applying(command, at: fixture.instant).book
    }

    @Test("A unit edit records the account and currency before and after")
    func unitEdit() throws {
        let ledger = fixture.ledger
        let unit = ledger.unit
        let book = try LedgerBook(
            spaceID: ledger.metadata.spaceID, accounts: [ledger.account], units: [unit])
        let updated = try AccountUnit(id: unit.id, metadata: unit.metadata, account: unit.account, currency: .usd)
        let result = try edit(
            book, label: "unit", target: .unit(.init(spaceID: book.spaceID, id: unit.id)), operation: .unit(updated))
        #expect(
            result.revisions.last?.detailedChange
                == DetailedRevisionChange(
                    before: .unit(account: unit.account, currency: .eur),
                    after: .unit(account: unit.account, currency: .usd), reason: reason))
    }

    @Test("A category edit records the name, parent and applicability before and after")
    func categoryEdit() throws {
        let category = try Category(
            metadata: fixture.ledger.metadata, name: "Synthetic", applicability: .expense,
            color: .housing)
        let book = try LedgerBook(spaceID: fixture.book.spaceID, catalog: .init(categories: [category]))
        let updated = try Category(
            id: category.id, metadata: category.metadata, name: "Renamed", applicability: .both, color: .housing)
        let result = try edit(
            book, label: "category", target: .category(.init(spaceID: book.spaceID, id: category.id)),
            operation: .category(updated))
        #expect(
            result.revisions.last?.detailedChange
                == DetailedRevisionChange(
                    before: .category(name: "Synthetic", parent: nil, applicability: .expense),
                    after: .category(name: "Renamed", parent: nil, applicability: .both), reason: reason))
    }

    @Test("A counterparty edit records the name and roles before and after")
    func counterpartyEdit() throws {
        let counterparty = try Counterparty(
            metadata: fixture.ledger.metadata, name: "Synthetic merchant", roles: [.merchant])
        let book = try LedgerBook(spaceID: fixture.book.spaceID, catalog: .init(counterparties: [counterparty]))
        let updated = try Counterparty(
            id: counterparty.id, metadata: counterparty.metadata, name: "Synthetic person", roles: [.person])
        let result = try edit(
            book, label: "counterparty",
            target: .counterparty(.init(spaceID: book.spaceID, id: counterparty.id)), operation: .counterparty(updated))
        #expect(
            result.revisions.last?.detailedChange
                == DetailedRevisionChange(
                    before: .counterparty(name: "Synthetic merchant", roles: [.merchant]),
                    after: .counterparty(name: "Synthetic person", roles: [.person]), reason: reason))
    }

    @Test("Trash and restore keep the event content, so they record no detailed change")
    func trashAndRestore() throws {
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let target = LedgerEntityReference.event(.init(spaceID: fixture.book.spaceID, id: event.id))
        let created = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts, units: fixture.book.units,
            openings: fixture.book.openings, events: [event])
        let removed = try edit(created, label: "remove", target: target, operation: .trashEvents([event.id]))
        #expect(removed.revisions.map(\.detailedChange) == [nil])
        let group = try #require(removed.trash.first).group.id
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "restore", expectedRevisions: [.init(target: target, revision: Revision(1))]),
            operations: [.restore(group)], authorDeviceID: UUID(), detailedHistory: true, reason: reason)
        let restored = try removed.applying(command, at: fixture.instant).book
        #expect(restored.revisions.map(\.detailedChange) == [nil, nil])
    }
}
