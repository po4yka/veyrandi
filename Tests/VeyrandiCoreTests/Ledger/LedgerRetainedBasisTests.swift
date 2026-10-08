import Foundation
import Testing
import VeyrandiCore

@Suite("Retained reconciliation and refund bases")
struct LedgerRetainedBasisTests {
    @Test("Reconciliation retains the financial cutoff and a scoped account unit")
    func reconciliationBasis() throws {
        let fixture = try LedgerFixture()
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let basis = try ReconciliationBasis(
            unit: fixture.unit, cutoff: date, statement: Money("100", currency: .eur),
            ledger: Money("95", currency: .eur), ledgerGeneration: Revision(3), dateBasis: .financial
        )
        let reconciliation = try Reconciliation(metadata: fixture.metadata, basis: basis)
        #expect(reconciliation.basis.dateBasis == .financial)
        #expect(reconciliation.basis.ledgerGeneration == Revision(3))
        #expect(reconciliation.accountUnit.id == fixture.unit.id)
        #expect(try reconciliation.difference == Money("5", currency: .eur))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try Reconciliation(metadata: RecordMetadata(spaceID: .init()), basis: basis)
        }
    }

    @Test("Reconciliation accepts only the financial date basis and a matching adjustment")
    func reconciliationIsConsistent() throws {
        let fixture = try LedgerFixture()
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        for unsupported in [LedgerDateBasis.bankBooking, .bankValue, .eventLocal] {
            #expect(throws: DomainValidationError.invalidValue("reconciliation date basis")) {
                try ReconciliationBasis(
                    unit: fixture.unit, cutoff: date, statement: Money("100", currency: .eur),
                    ledger: Money("95", currency: .eur), ledgerGeneration: Revision(1),
                    dateBasis: unsupported)
            }
        }
        let adjustment = ScopedReference<LedgerEvent>(spaceID: fixture.metadata.spaceID, id: .init())
        let equal = try ReconciliationBasis(
            unit: fixture.unit, cutoff: date, statement: Money("95", currency: .eur),
            ledger: Money("95", currency: .eur), ledgerGeneration: Revision(1))
        #expect(throws: DomainValidationError.invalidValue("reconciliation adjustment")) {
            try Reconciliation(metadata: fixture.metadata, basis: equal, adjustment: adjustment)
        }
        _ = try Reconciliation(metadata: fixture.metadata, basis: equal)
        let different = try ReconciliationBasis(
            unit: fixture.unit, cutoff: date, statement: Money("100", currency: .eur),
            ledger: Money("95", currency: .eur), ledgerGeneration: Revision(1))
        _ = try Reconciliation(metadata: fixture.metadata, basis: different, adjustment: adjustment)
    }

    @Test("A reconciliation made against an earlier book generation never produces an adjustment")
    func staleBasisConflicts() throws {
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
            ledger: Money("100", currency: .eur), ledgerGeneration: book.generation.advanced())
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
        let purchase = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: .init())
        let allocation = try RefundAllocation(
            refund: fixture.componentReference, purchase: purchase,
            amount: received,
            coverageBasis: .init(purchaseMoney: Money("120", currency: .eur), conversionBasis: rate)
        )
        let link = try RefundLink(metadata: fixture.metadata, allocation: allocation, received: received)
        try RefundLink.validateAllocations([link], refund: fixture.componentReference, received: received)
        #expect(link.amount == received)
        #expect(
            try RefundLink.excess(of: [link], purchase: purchase, cost: Money("100", currency: .eur))
                == Money("20", currency: .eur))
        #expect(link.allocation.coverageBasis?.conversionBasis == rate)
        #expect(throws: DomainValidationError.missingReference("refund conversion")) {
            try RefundAllocation(
                refund: fixture.componentReference, purchase: allocation.purchase, amount: received,
                coverageBasis: .init(purchaseMoney: Money("120", currency: .eur))
            )
        }
    }

    @Test("An unused conversion basis is rejected on a same-currency refund coverage")
    func sameCurrencyRefundRejectsBasis() throws {
        let fixture = try LedgerFixture()
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: .init(source: "Synthetic accepted rate", date: FinancialDate(year: 2026, month: 10, day: 3)))
        let purchase = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: .init())
        #expect(throws: DomainValidationError.invalidValue("refund conversion basis")) {
            try RefundAllocation(
                refund: fixture.componentReference, purchase: purchase, amount: Money("50", currency: .eur),
                coverageBasis: .init(purchaseMoney: Money("50", currency: .eur), conversionBasis: rate))
        }
        _ = try RefundAllocation(
            refund: fixture.componentReference, purchase: purchase, amount: Money("50", currency: .eur),
            coverageBasis: .init(purchaseMoney: Money("50", currency: .eur)))
    }

    @Test("Refund coverage conversion uses the exact rate product")
    func refundConversionIsExact() throws {
        let fixture = try LedgerFixture()
        let purchase = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: .init())
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        func allocation(rate: String, covered amount: String) throws -> RefundAllocation {
            let basis = try ExchangeRateBasis(
                pair: .init(source: .eur, destination: .usd), rate: ExactDecimal(rate),
                provenance: .init(source: "Synthetic accepted rate", date: date))
            return try RefundAllocation(
                refund: fixture.componentReference, purchase: purchase, amount: Money(amount, currency: .usd),
                coverageBasis: .init(purchaseMoney: Money("1234.56", currency: .eur), conversionBasis: basis))
        }
        // 1234.56 x 0.50000405002592016588906168999481596683 = 617.2850...096448, which rounds up to 617.29.
        let longRate = "0.50000405002592016588906168999481596683"
        _ = try allocation(rate: longRate, covered: "617.29")
        #expect(throws: DomainValidationError.invalidValue("refund converted coverage")) {
            try allocation(rate: longRate, covered: "617.28")
        }
        _ = try allocation(rate: "0.5", covered: "617.28")
    }

    @Test("A refund cannot cover itself and a pair is covered once")
    func refundCoverageIsNotSelfOrDuplicate() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let purchase = ScopedReference<EventComponent>(spaceID: space, id: .init())
        let received = try Money("100", currency: .eur)
        #expect(throws: DomainValidationError.invalidValue("refund self coverage")) {
            try RefundAllocation(
                refund: fixture.componentReference, purchase: fixture.componentReference,
                amount: Money("10", currency: .eur), coverageBasis: .init(purchaseMoney: Money("10", currency: .eur)))
        }
        func link(
            _ amount: String, purchase: ScopedReference<EventComponent>, state: LifecycleState = .active
        ) throws -> RefundLink {
            try RefundLink(
                metadata: RecordMetadata.fixture(
                    spaceID: space, createdAt: Date(timeIntervalSince1970: 0), state: state),
                allocation: .init(
                    refund: fixture.componentReference, purchase: purchase, amount: Money(amount, currency: .eur),
                    coverageBasis: .init(purchaseMoney: Money(amount, currency: .eur))),
                received: received)
        }
        let first = try link("30", purchase: purchase)
        let second = try link("20", purchase: purchase)
        #expect(throws: DomainValidationError.invalidValue("duplicate refund coverage")) {
            try RefundLink.validateAllocations([first, second], refund: fixture.componentReference, received: received)
        }
        let trashed = try link("20", purchase: purchase, state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        try RefundLink.validateAllocations([first, trashed], refund: fixture.componentReference, received: received)
        let otherPurchase = try link("20", purchase: .init(spaceID: space, id: .init()))
        try RefundLink.validateAllocations(
            [first, otherPurchase], refund: fixture.componentReference, received: received)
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

    @Test("Purchase excess sums the effective links of one purchase")
    func purchaseExcessAggregatesLinks() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let purchase = ScopedReference<EventComponent>(spaceID: space, id: .init())
        let other = ScopedReference<EventComponent>(spaceID: space, id: .init())
        let cost = try Money("100", currency: .eur)
        func link(
            _ amount: String, purchase: ScopedReference<EventComponent>?, state: LifecycleState = .active
        ) throws -> RefundLink {
            let money = try Money(amount, currency: .eur)
            return try RefundLink(
                metadata: RecordMetadata.fixture(
                    spaceID: space, createdAt: Date(timeIntervalSince1970: 0), state: state),
                allocation: .init(
                    refund: fixture.componentReference, purchase: purchase, amount: money,
                    coverageBasis: purchase == nil ? nil : .init(purchaseMoney: money)),
                received: money)
        }
        // Two 60 EUR refunds cover a 100 EUR purchase twice over: 120 - 100.
        let two = [try link("60", purchase: purchase), try link("60", purchase: purchase)]
        #expect(try RefundLink.excess(of: two, purchase: purchase, cost: cost) == Money("20", currency: .eur))
        // A trashed link and a link to another purchase do not count.
        let noisy = [
            try link("60", purchase: purchase),
            try link("60", purchase: purchase, state: .trashed(removedAt: Date(timeIntervalSince1970: 1))),
            try link("60", purchase: other),
        ]
        #expect(try RefundLink.excess(of: noisy, purchase: purchase, cost: cost) == Money("0", currency: .eur))
        // An unlinked refund counts for no purchase.
        let unlinked = [try link("500", purchase: nil)]
        #expect(try RefundLink.excess(of: unlinked, purchase: purchase, cost: cost) == Money("0", currency: .eur))
        // One link equal to the cost leaves no excess.
        let exact = [try link("100", purchase: purchase)]
        #expect(try RefundLink.excess(of: exact, purchase: purchase, cost: cost) == Money("0", currency: .eur))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try RefundLink.excess(of: two, purchase: purchase, cost: Money("100", currency: .usd))
        }
    }
}
