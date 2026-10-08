import Testing
import VeyrandiCore

@Suite struct BusinessReviewTests {
    private func read(
        _ fixture: LifeReviewFixture, events: [LedgerEvent], extra: [(Account, AccountUnit)] = [],
        allocations: [(LedgerEvent, BusinessPurpose, Money)]
    ) throws -> BusinessCalculationRead {
        let items = try allocations.map { event, purpose, share in
            try BusinessAllocation(
                metadata: fixture.base.metadata,
                component: .init(spaceID: fixture.space, id: #require(event.components.first).id),
                definition: .init(purpose: purpose, share: share))
        }
        return BusinessCalculationRead(
            source: try fixture.source(events, extra: extra),
            period: try .init(start: fixture.base.day, end: fixture.base.day),
            allocations: items)
    }

    // G-life-1
    @Test(arguments: [("40", true), ("41", false)])
    func reimbursementOfABalancedPrincipalUsesItsLinkedSide(_ share: String, _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let (positionAccount, position) = try fixture.positionUnit()
        let receipt = try fixture.balancedReceipt(position: "40", cash: "40", positionUnit: position)
        let read = try read(
            fixture, events: [receipt], extra: [(positionAccount, position)],
            allocations: [(receipt, .reimbursement, Money(share, currency: .usd))])
        if valid {
            let result = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
            #expect(result.value?.reimbursements.value == (try ExactRational(ExactDecimal("40"))))
        } else {
            #expect(throws: DomainValidationError.outOfRange("business actual shares")) {
                try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
            }
        }
    }

    @Test func reimbursementOfAnUnbalancedMixedPrincipalIsRejected() throws {
        let fixture = try LifeReviewFixture()
        let (positionAccount, position) = try fixture.positionUnit()
        let receipt = try fixture.balancedReceipt(
            position: "40", cash: "30", component: "10", positionUnit: position)
        let read = try read(
            fixture, events: [receipt], extra: [(positionAccount, position)],
            allocations: [(receipt, .reimbursement, Money("10", currency: .usd))])
        #expect(throws: DomainValidationError.invalidValue("unbalanced debt settlement")) {
            try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        }
    }

    // G-life-4
    @Test func missingAcceptedRateIsNotACurrencyMismatch() throws {
        let fixture = try LifeReviewFixture()
        let (euroAccount, euro) = try fixture.eurUnit()
        let income = try fixture.eurEvent(.income, "100", unit: euro, rates: [])
        let read = try read(
            fixture, events: [income], extra: [(euroAccount, euro)],
            allocations: [(income, .income, Money("10", currency: .usd))])
        #expect(throws: DomainValidationError.missingReference("accepted conversion basis")) {
            try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        }
    }

    // A rate dated after the event is rejected by the ledger, so it never reaches a calculation.
    @Test func rateDatedAfterTheEventIsRejectedByTheLedger() throws {
        let fixture = try LifeReviewFixture()
        let (_, euro) = try fixture.eurUnit()
        let later = try FinancialDate(year: 2026, month: 10, day: 2)
        let rate = try fixture.eurRate("1.25", on: later)
        #expect(throws: DomainValidationError.invalidValue("conversion rate date")) {
            try fixture.eurEvent(.income, "100", unit: euro, rates: [rate])
        }
    }

    // F482
    @Test(arguments: [(["40.09"], true), (["40.10"], false), (["20.05", "20.04"], true)])
    func foreignShareIsQuantizedToTheComponentMinorUnits(_ shares: [String], _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let (euroAccount, euro) = try fixture.eurUnit()
        let rate = try fixture.eurRate("1.25", on: fixture.base.day)
        let income = try fixture.eurEvent(.income, "32.07", unit: euro, rates: [rate])
        let read = try read(
            fixture, events: [income], extra: [(euroAccount, euro)],
            allocations: shares.map { (income, .income, try Money($0, currency: .usd)) })
        if valid {
            _ = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        } else {
            #expect(throws: DomainValidationError.outOfRange("business actual shares")) {
                try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
            }
        }
    }

    // F471
    private func clientRead(_ fixture: LifeCalculationFixture, party: Counterparty) throws -> BusinessCalculationRead {
        let base = fixture.base
        let event = try fixture.event(.income, amount: "100")
        let allocation = try BusinessAllocation(
            metadata: base.metadata,
            component: .init(spaceID: base.metadata.spaceID, id: #require(event.components.first).id),
            client: .init(spaceID: base.metadata.spaceID, id: party.id),
            definition: .init(purpose: .income, share: Money("100", currency: .usd)))
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit], openings: [base.opening],
            events: [event], catalog: .init(counterparties: [party]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        return BusinessCalculationRead(
            source: try .init(context: context, ledger: ledger), period: try .init(start: base.day, end: base.day),
            allocations: [allocation])
    }

    @Test func clientWithoutTheClientRoleIsRejected() throws {
        let fixture = try LifeCalculationFixture()
        let party = try Counterparty(metadata: fixture.base.metadata, name: "Synthetic shop", roles: [.merchant])
        let read = try clientRead(fixture, party: party)
        #expect(throws: DomainValidationError.invalidValue("business client role")) {
            try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func removedClientIsRejected() throws {
        let fixture = try LifeCalculationFixture()
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.base.metadata.spaceID, createdAt: fixture.base.metadata.createdAt,
            state: .trashed(removedAt: fixture.base.metadata.createdAt))
        let party = try Counterparty(metadata: removed, name: "Synthetic client", roles: [.client])
        let read = try clientRead(fixture, party: party)
        #expect(throws: DomainValidationError.missingReference("business client")) {
            try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func clientRecordIsCaptured() throws {
        let fixture = try LifeCalculationFixture()
        let party = try Counterparty(metadata: fixture.base.metadata, name: "Synthetic client", roles: [.client])
        let read = try clientRead(fixture, party: party)
        let result = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        let pointer = EntityPointer(
            ScopedReference<Counterparty>(spaceID: fixture.base.metadata.spaceID, id: party.id))
        #expect(result.context.inputs.contains { $0.reference == pointer && $0.revision == party.metadata.revision })
    }

    // F487
    @Test func refundLargerThanExpensesIsDisclosedAndNeverRaisesTheTaxBase() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let income = try fixture.event(.income, amount: "100")
        let expense = try base.expense("20")
        let refund = try fixture.event(.refund, amount: "50")
        let events = [income, expense, refund]
        let purposes: [BusinessPurpose] = [.income, .expense, .expense]
        let allocations = try zip(events, purposes).map { event, purpose in
            let component = try #require(event.components.first)
            return try BusinessAllocation(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                definition: .init(purpose: purpose, share: component.amount))
        }
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let rule = try ManualTaxRule(
            metadata: base.metadata, name: "User rate", effective: period, method: .rate(ExactDecimal("0.1")))
        let read = BusinessCalculationRead(
            source: try fixture.source(events), period: period, allocations: allocations,
            taxes: [.init(rule: rule, base: .positiveProfit)])
        let result = try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        #expect(result.value?.expenses.value == (try ExactRational(ExactDecimal("-30"))))
        #expect(result.gaps == ["business-net-negative-expense"])
        #expect(result.value?.estimatedTax.value == (try ExactRational(ExactDecimal("10"))))
    }

    // F484
    private func taxRead(
        _ fixture: LifeCalculationFixture, metadata: RecordMetadata? = nil, effective: FinancialDateRange? = nil
    ) throws -> (BusinessCalculationRead, ManualTaxRule) {
        let base = fixture.base
        let event = try fixture.event(.income, amount: "100")
        let component = try #require(event.components.first)
        let allocation = try BusinessAllocation(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
            definition: .init(purpose: .income, share: component.amount))
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let rule = try ManualTaxRule(
            metadata: metadata ?? base.metadata, name: "User rate", effective: effective ?? period,
            method: .rate(ExactDecimal("0.1")))
        let read = BusinessCalculationRead(
            source: try fixture.source([event]), period: period, allocations: [allocation],
            taxes: [.init(rule: rule, base: .income)])
        return (read, rule)
    }

    @Test func ruleThatEndedBeforeThePeriodEndGivesZeroTaxAndAGap() throws {
        let fixture = try LifeCalculationFixture()
        let day = fixture.base.day
        let ended = try FinancialDateRange(start: day.adding(days: -3), end: day.adding(days: -1))
        let (read, rule) = try taxRead(fixture, effective: ended)
        let result = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        #expect(result.value?.income.value == (try ExactRational(ExactDecimal("100"))))
        #expect(result.value?.estimatedTax.value == .zero)
        #expect(result.gaps == ["business-tax-rule-not-effective"])
        let pointer = EntityPointer(
            ScopedReference<ManualTaxRule>(spaceID: fixture.base.metadata.spaceID, id: rule.id))
        #expect(result.context.inputs.contains { $0.reference == pointer })
    }

    @Test func removedRuleIsSkippedWithoutAGap() throws {
        let fixture = try LifeCalculationFixture()
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.base.metadata.spaceID, createdAt: fixture.base.metadata.createdAt,
            state: .trashed(removedAt: fixture.base.metadata.createdAt))
        let (read, rule) = try taxRead(fixture, metadata: removed)
        let result = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        #expect(result.value?.estimatedTax.value == .zero)
        #expect(result.gaps.isEmpty)
        let pointer = EntityPointer(
            ScopedReference<ManualTaxRule>(spaceID: fixture.base.metadata.spaceID, id: rule.id))
        #expect(result.context.inputs.contains { $0.reference == pointer })
    }
}
