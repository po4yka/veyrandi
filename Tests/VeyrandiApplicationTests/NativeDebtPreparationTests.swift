import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtPreparationTests {
    @Test func changingTheDebtCurrencyClearsOnlyAnIncompatibleLink() throws {
        let fixture = try NativeEntryFixture()
        var input = NativeDebtInput(spaceID: fixture.space, opened: fixture.day)
        input.selectCurrency(.eur)
        let linked = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        input.linkedUnit = linked
        input.selectCurrency(.eur)
        #expect(input.linkedUnit == linked)
        input.selectCurrency(try Currency(code: "GEL"))
        #expect(input.linkedUnit == nil)
        #expect(input.currency?.code == "GEL")
    }

    @Test func explicitDebtReviewKeepsOriginalCurrencyAndBasisWithoutCashMovement() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let owner = try LocalIdentity(displayName: "Synthetic debt preparation owner")
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
        var input = NativeDebtInput(spaceID: book.spaceID, opened: fixture.day)
        #expect(input.currency == nil)
        #expect(input.direction == .owed)
        #expect(input.policy?.accrual == .interestFree)
        input.name = "Personal loan"; input.currency = .eur; input.direction = .owed
        input.policy = .init(accrual: .interestFree)
        let principal = try Money("100", currency: .eur)
        let prepared = try NativeDebtPreparation.prepare(
            input, principal: principal, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.expectedBasis == read.basis)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.source.debt.id == input.debtID)
        #expect(prepared.source.debt.definition.principal == principal)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.capital.debts == [prepared.source])
        #expect(accepted.openings == book.openings)
        #expect(accepted.events == book.events)
    }

    @Test func aContinuedInputKeepsTheEnteredFieldsAndTakesANewOperation() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let owner = try LocalIdentity(displayName: "Synthetic debt continuation owner")
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
        var new = NativeDebtInput(spaceID: book.spaceID, opened: fixture.day)
        new.name = "Personal loan"; new.currency = .eur; new.direction = .owed
        new.policy = .init(accrual: .interestFree)
        #expect(new.isNew)
        #expect(new.originalPrincipal == nil)
        #expect(!new.isSettled)
        let next = new.continued(among: [])
        #expect(next.isNew)
        #expect(next.operationID != new.operationID)
        #expect(next.debtID != new.debtID)
        #expect(next.spaceID == new.spaceID)
        #expect(next.name == "Personal loan")
        #expect(next.currency == .eur)
        #expect(next.direction == .owed)
        #expect(next.policy == new.policy)
        #expect(next.opened == fixture.day)

        let principal = try Money("100", currency: .eur)
        let prepared = try NativeDebtPreparation.prepare(
            new, principal: principal, read: read, deviceID: fixture.device, at: fixture.instant)
        let debts = try book.applying(prepared.command, at: fixture.instant).book.capital.debts
        var edit = try NativeDebtInput(editing: prepared.source)
        #expect(!edit.isNew)
        #expect(edit.originalPrincipal == principal)
        #expect(!edit.isSettled)
        edit.name = "Renamed loan"
        let again = edit.continued(among: debts)
        #expect(again.debtID == prepared.source.debt.id)
        #expect(again.operationID != edit.operationID)
        #expect(again.original == prepared.source)
        #expect(again.name == "Renamed loan")
        #expect(edit.continued(among: []).debtID == prepared.source.debt.id)
    }
}
