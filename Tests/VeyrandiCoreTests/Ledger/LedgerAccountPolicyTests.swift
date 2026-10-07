import Foundation
import Testing
import VeyrandiCore

@Suite("Account inclusion policy")
struct LedgerAccountPolicyTests {
    @Test("Credit and investment accounts cannot enable liquid funding", arguments: [AccountType.credit, .investment])
    func liquidFundingRejectedForNonCashTypes(type: AccountType) throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.invalidValue("account liquid funding")) {
            try Account(
                metadata: fixture.metadata, name: "Synthetic", type: type,
                inclusion: AccountInclusionPolicy(liquidFunding: true))
        }
    }

    @Test("A deposit account may opt in to liquid funding and cash types default to it")
    func depositOverrideAndDefaults() throws {
        let fixture = try LedgerFixture()
        let deposit = try Account(
            metadata: fixture.metadata, name: "Synthetic deposit", type: .deposit,
            inclusion: AccountInclusionPolicy(liquidFunding: true))
        #expect(deposit.inclusion.liquidFunding)
        for type in [AccountType.bank, .cash, .savings] {
            #expect(try Account(metadata: fixture.metadata, name: "Synthetic", type: type).inclusion.liquidFunding)
        }
        for type in [AccountType.credit, .investment, .deposit] {
            #expect(try !Account(metadata: fixture.metadata, name: "Synthetic", type: type).inclusion.liquidFunding)
        }
    }
}
