import CostOfLifeCore
import Foundation
import Testing

@Suite("Ledger command safety")
struct LedgerBookCommandSafetyTests {
    @Test("Stale batch and changed typed payload cannot produce a second effect")
    func atomicFailureAndPayload() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let identity = try CommandIdentity(payloadDigest: "same-label")
        let command = try LedgerCommand(identity: identity, operations: [.event(event)], authorDeviceID: UUID())
        let accepted = try fixture.book.applying(command, at: fixture.instant).book
        let other = try fixture.ledger.expense("5", date: fixture.day)
        let changed = try LedgerCommand(
            identity: identity, operations: [.event(other)], authorDeviceID: command.authorDeviceID)
        #expect(throws: DomainValidationError.conflict) { try accepted.applying(changed, at: fixture.instant) }
        let ref = LedgerEntityReference.opening(fixture.opening.accountUnitOpeningReference)
        let stale = try CommandIdentity(
            payloadDigest: "batch", expectedRevisions: [.init(target: ref, revision: Revision(9))])
        let failure = try LedgerCommand(
            identity: stale, operations: [.event(other), .opening(fixture.opening)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.conflict) { try accepted.applying(failure, at: fixture.instant) }
        #expect(accepted.events.count == 1)
        #expect(accepted.journal.count == 1)
        #expect(accepted.generation == Revision(1))
        #expect(
            try accepted.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("80", currency: .eur)))
    }

    @Test("Opening correction reanchors once and negative balances expose a separate deficit")
    func openingAndDeficit() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("120", date: fixture.day)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts,
            units: fixture.book.units, openings: fixture.book.openings, events: [event])
        let result = try book.balance(for: fixture.opening.accountUnit, asOf: fixture.day)
        #expect(result.basis == .anchored(try Money("-20", currency: .eur)))
        #expect(result.deficit == (try Money("20", currency: .eur)))
        let future = try fixture.day.adding(days: 1)
        let updated = try AccountOpening(
            id: fixture.opening.id, metadata: fixture.ledger.metadata,
            unit: fixture.ledger.unit, amount: Money("50", currency: .eur), date: future)
        let ref = LedgerEntityReference.opening(fixture.opening.accountUnitOpeningReference)
        let identity = try CommandIdentity(
            payloadDigest: "opening", expectedRevisions: [.init(target: ref, revision: .initial)])
        let command = try LedgerCommand(identity: identity, operations: [.opening(updated)], authorDeviceID: UUID())
        let replacement = try book.applying(command, at: fixture.instant).book
        #expect(
            try replacement.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis == .unknownBeforeOpening)
        #expect(
            try replacement.balance(for: fixture.opening.accountUnit, asOf: future).basis
                == .anchored(Money("50", currency: .eur)))
        #expect(try replacement.applying(command, at: fixture.instant).book == replacement)
    }

    @Test("Catalog creation and category rename keep accepted classification identity")
    func catalogCommands() throws {
        let fixture = try LedgerExecutionFixture()
        let category = try Category(metadata: fixture.ledger.metadata, name: "Synthetic category")
        let counterparty = try Counterparty(metadata: fixture.ledger.metadata, name: "Synthetic merchant")
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "catalog"),
            operations: [.category(category), .counterparty(counterparty)], authorDeviceID: UUID())
        let first = try fixture.book.applying(command, at: fixture.instant).book
        let renamed = try Category(id: category.id, metadata: category.metadata, name: "Renamed")
        let target = LedgerEntityReference.category(.init(spaceID: first.spaceID, id: category.id))
        let identity = try CommandIdentity(
            payloadDigest: "rename", expectedRevisions: [.init(target: target, revision: .initial)])
        let rename = try LedgerCommand(identity: identity, operations: [.category(renamed)], authorDeviceID: UUID())
        let second = try first.applying(rename, at: fixture.instant).book
        #expect(second.catalog.categories[0].id == category.id)
        #expect(second.catalog.categories[0].metadata.revision == Revision(1))
        #expect(second.catalog.counterparties[0].id == counterparty.id)
    }
}

struct LedgerExecutionFixture {
    let ledger: LedgerFixture
    let day: FinancialDate
    let instant = Date(timeIntervalSince1970: 100)
    let opening: AccountOpening
    let book: LedgerBook

    init() throws {
        ledger = try LedgerFixture()
        day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(id: ledger.unit.account.id, metadata: ledger.metadata, name: "Synthetic", type: .bank)
        opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("100", currency: .eur), date: day)
        book = try LedgerBook(
            spaceID: ledger.metadata.spaceID, accounts: [account], units: [ledger.unit], openings: [opening])
    }
}

extension AccountOpening {
    var accountUnitOpeningReference: ScopedReference<AccountOpening> {
        .init(spaceID: metadata.spaceID, id: id)
    }
}
