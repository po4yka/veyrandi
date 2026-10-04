import CostOfLifeCore
import Foundation
import Testing

@Suite("Historical account type audit regressions")
struct LedgerAccountTypeAuditTests {
    @Test("An anchored account cannot change its economic type")
    func anchoredAccountTypeIsStable() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit], openings: [opening])
        let replacement = try Account(
            id: fixture.account.id, metadata: fixture.metadata, name: "Updated", type: .credit)
        let command = try edit(replacement, fixture: fixture)
        #expect(throws: DomainValidationError.invalidState("historical account type")) {
            try book.applying(command, at: Date(timeIntervalSince1970: 100))
        }
        #expect(book.accounts == [fixture.account])
    }

    @Test("A unit without history can change account type")
    func unusedAccountCanChangeType() throws {
        let fixture = try LedgerFixture()
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit])
        let replacement = try Account(
            id: fixture.account.id, metadata: fixture.metadata, name: "Updated", type: .credit)
        let application = try book.applying(edit(replacement, fixture: fixture), at: Date(timeIntervalSince1970: 100))
        #expect(application.book.accounts.first?.type == .credit)
    }

    private func edit(_ account: Account, fixture: LedgerFixture) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "synthetic-account-edit",
                expectedRevisions: [
                    .init(target: .account(fixture.unit.account), revision: fixture.metadata.revision)
                ]),
            operations: [.account(account)], authorDeviceID: UUID())
    }

    @Test("Historical ownership cannot bypass the type guard", arguments: [false, true])
    func historicalUnitCannotBeReparented(includeTypeEdit: Bool) throws {
        let fixture = try LedgerExecutionFixture()
        let other = try Account(metadata: fixture.ledger.metadata, name: "Other", type: .bank)
        let moved = try AccountUnit(
            id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata,
            account: .init(spaceID: fixture.book.spaceID, id: other.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [other],
            units: fixture.book.units, openings: fixture.book.openings)
        let replacement = try Account(
            id: fixture.ledger.account.id, metadata: fixture.ledger.metadata, name: "Updated", type: .credit)
        var operations: [LedgerCommandOperation] = [.unit(moved)]
        var expected = [ExpectedLedgerRevision(target: .unit(fixture.opening.accountUnit), revision: .initial)]
        if includeTypeEdit {
            operations.append(.account(replacement))
            expected.append(.init(target: .account(fixture.ledger.unit.account), revision: .initial))
        }
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "reparent-history", expectedRevisions: expected),
            operations: operations, authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical unit account")) {
            try book.applying(command, at: fixture.instant)
        }
        #expect(book.units == fixture.book.units)
    }

    @Test("Corrected movements retain pre-command unit ownership protection")
    func correctedMovementCannotReleaseHistoricalOwnership() throws {
        let fixture = try LedgerExecutionFixture()
        let other = try Account(metadata: fixture.ledger.metadata, name: "Other", type: .bank)
        let destination = try Account(metadata: fixture.ledger.metadata, name: "Destination", type: .cash)
        let otherUnit = try AccountUnit(
            metadata: fixture.ledger.metadata, account: .init(spaceID: fixture.book.spaceID, id: other.id),
            currency: .eur)
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let movement = try AccountMovement(
            id: event.movements[0].id, metadata: fixture.ledger.metadata,
            component: event.movements[0].component, unit: otherUnit, amount: event.movements[0].amount)
        let corrected = try LedgerEvent(
            id: event.id, metadata: fixture.ledger.metadata, dates: event.dates,
            content: .init(components: event.components, movements: [movement]))
        let moved = try AccountUnit(
            id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata,
            account: .init(spaceID: fixture.book.spaceID, id: destination.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [other, destination],
            units: fixture.book.units + [otherUnit], events: [event])
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "correct-then-reparent",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: book.spaceID, id: event.id)), revision: .initial),
                    .init(target: .unit(fixture.opening.accountUnit), revision: .initial),
                ]), operations: [.event(corrected), .unit(moved)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical unit account")) {
            try book.applying(command, at: fixture.instant)
        }
    }

    @Test("Unused unit ownership remains editable")
    func unusedUnitCanBeReparented() throws {
        let fixture = try LedgerFixture()
        let other = try Account(metadata: fixture.metadata, name: "Other", type: .bank)
        let moved = try AccountUnit(
            id: fixture.unit.id, metadata: fixture.metadata,
            account: .init(spaceID: fixture.metadata.spaceID, id: other.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account, other], units: [fixture.unit])
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "reparent-unused",
                expectedRevisions: [
                    .init(target: .unit(.init(spaceID: book.spaceID, id: moved.id)), revision: .initial)
                ]), operations: [.unit(moved)], authorDeviceID: UUID())
        let application = try book.applying(command, at: Date(timeIntervalSince1970: 100))
        #expect(application.book.units.first?.account == moved.account)
    }
}
