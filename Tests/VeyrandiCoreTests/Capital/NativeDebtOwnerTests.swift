import Foundation
import Testing
import VeyrandiCore

@Suite("Native debt owner ledger boundary")
struct NativeDebtOwnerTests {
    @Test("Noncash owner creation is accepted once and remains an exact Core debt position")
    func createNoncashOwner() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let day = try FinancialDate(year: 2026, month: 10, day: 14)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("500", currency: .eur), date: day)
        let book = try LedgerBook(
            spaceID: space, accounts: [fixture.account], units: [fixture.unit], openings: [opening])
        let debt = try Debt(
            metadata: fixture.metadata,
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: day, policy: .init(accrual: .interestFree))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic debt owner"), operations: [.debt(plan)], authorDeviceID: UUID())
        let accepted = try book.applying(command, at: Date(timeIntervalSince1970: 100))
        let owner = try #require(accepted.book.capital.debts.first)
        #expect(owner.debt.definition == plan.debt.definition)
        #expect(owner.opened == day)
        #expect(owner.settlements.isEmpty)
        #expect(
            try accepted.book.balance(for: opening.accountUnit, asOf: day).basis
                == .anchored(Money("500", currency: .eur)))
        let basis = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: accepted.book.generation,
            accessRevision: .init(spaceID: space, generation: .initial))
        let context = try FinancialCalculationContext(basis: basis, cutoff: day, reportingCurrency: .eur)
        let result = try DebtEngine.evaluate(
            owner.calculation(events: accepted.book.events), context: context, currentBasis: basis)
        let position = try #require(result.value)
        let expectedPrincipal = try ExactRational(ExactDecimal("100"))
        #expect(position.principal.value == expectedPrincipal)
        let replay = try accepted.book.applying(command, at: Date(timeIntervalSince1970: 200))
        #expect(replay.replayed)
        #expect(replay.book == accepted.book)
        #expect(replay.result == accepted.result)
    }
}
