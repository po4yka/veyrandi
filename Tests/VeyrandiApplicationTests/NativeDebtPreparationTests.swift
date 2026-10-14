import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtPreparationTests {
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
        #expect(input.direction == nil)
        #expect(input.policy == nil)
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
}
