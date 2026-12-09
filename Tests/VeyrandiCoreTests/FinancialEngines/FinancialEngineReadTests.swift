import Foundation
import Testing
import VeyrandiCore

struct FinancialEngineReadTests {
    @Test func ledgerGenerationMustMatchCapturedRead() throws {
        let space = SpaceID()
        let ledger = try LedgerBook(spaceID: space, generation: Revision(1))
        let basis = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: AccessRevision(spaceID: space, generation: .initial))
        #expect(throws: DomainValidationError.conflict) { try FinancialEngineRead(ledger: ledger, basis: basis) }
    }

    @Test func fundingAdapterDerivesCashFromLedgerInsteadOfCallerBalance() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Cash", type: .cash)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        let day = try FinancialDate(year: 2026, month: 10, day: 1)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100", currency: .usd), date: day)
        let ledger = try LedgerBook(spaceID: space, accounts: [account], units: [unit], openings: [opening])
        let basis = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: AccessRevision(spaceID: space, generation: .initial))
        let read = try FinancialEngineRead(ledger: ledger, basis: basis)
        var supplied = FundingRecords()
        let reference = ScopedReference<AccountUnit>(spaceID: space, id: unit.id)
        supplied.balances[reference] = .anchored(try Money("999", currency: .usd))
        let funding = try read.fundingRead(cutoff: day, reportingCurrency: .usd, records: supplied)
        #expect(funding.records.balances[reference] == .anchored(try Money("100", currency: .usd)))
        #expect(funding.records.accounts == ledger.accounts)
        #expect(funding.records.units == ledger.units)
    }
}
