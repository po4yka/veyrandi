import Testing
import VeyrandiCore

@Suite("Retained reconciliation and refund bases")
struct LedgerRetainedBasisTests {
    @Test("Reconciliation retains bank value cutoff and a scoped account unit")
    func reconciliationBasis() throws {
        let fixture = try LedgerFixture()
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let basis = try ReconciliationBasis(
            unit: fixture.unit, cutoff: date, statement: Money("100", currency: .eur),
            ledger: Money("95", currency: .eur), ledgerGeneration: Revision(3), dateBasis: .bankValue
        )
        let reconciliation = try Reconciliation(metadata: fixture.metadata, basis: basis)
        #expect(reconciliation.basis.dateBasis == .bankValue)
        #expect(reconciliation.basis.ledgerGeneration == Revision(3))
        #expect(reconciliation.accountUnit.id == fixture.unit.id)
        #expect(try reconciliation.difference == Money("5", currency: .eur))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try Reconciliation(metadata: RecordMetadata(spaceID: .init()), basis: basis)
        }
    }

    @Test("A retained basis with a non-financial date basis never produces an adjustment")
    func nonFinancialBasisConflicts() throws {
        let fixture = try LedgerFixture()
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: date)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], openings: [opening])
        let basis = try ReconciliationBasis(
            unit: fixture.unit, cutoff: date, statement: Money("80", currency: .eur),
            ledger: Money("100", currency: .eur), ledgerGeneration: book.generation, dateBasis: .bankValue)
        let reconciliation = try Reconciliation(metadata: fixture.metadata, basis: basis)
        #expect(throws: DomainValidationError.conflict) { try book.reconciliationAdjustment(reconciliation) }
    }

    @Test("Foreign refund preserves received cash and original currency coverage")
    func originalCurrencyRefundCoverage() throws {
        let fixture = try LedgerFixture()
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: .init(source: "Synthetic accepted rate", date: date)
        )
        let received = try Money("144", currency: .usd)
        let allocation = try RefundAllocation(
            refund: fixture.componentReference, purchase: .init(spaceID: fixture.metadata.spaceID, id: .init()),
            amount: received,
            coverageBasis: .init(purchaseMoney: Money("120", currency: .eur), conversionBasis: rate)
        )
        let link = try RefundLink(metadata: fixture.metadata, allocation: allocation, received: received)
        try RefundLink.validateAllocations([link], refund: fixture.componentReference, received: received)
        #expect(link.amount == received)
        #expect(try link.excess(over: Money("100", currency: .eur)) == Money("20", currency: .eur))
        #expect(link.allocation.coverageBasis?.conversionBasis == rate)
        #expect(throws: DomainValidationError.missingReference("refund conversion")) {
            try RefundAllocation(
                refund: fixture.componentReference, purchase: allocation.purchase, amount: received,
                coverageBasis: .init(purchaseMoney: Money("120", currency: .eur))
            )
        }
    }

    @Test("Separate refund allocations can exactly cover received money")
    func completeRefundAllocations() throws {
        let fixture = try LedgerFixture()
        let received = try Money("100", currency: .eur)
        let links = try ["60", "40"].map { value in
            try RefundLink(
                metadata: fixture.metadata,
                allocation: .init(refund: fixture.componentReference, amount: Money(value, currency: .eur)),
                received: received
            )
        }
        try RefundLink.validateAllocations(links, refund: fixture.componentReference, received: received)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try RefundLink.validateAllocations(
                [links[0], links[0]], refund: fixture.componentReference, received: received)
        }
    }
}
