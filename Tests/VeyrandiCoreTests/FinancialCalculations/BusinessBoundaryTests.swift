import Testing
import VeyrandiCore

@Suite struct BusinessBoundaryTests {
    @Test func userTaxFollowsOperatingProfitAndReimbursementIsNotIncome() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let income = try fixture.event(.income, amount: "40")
        let expense = try base.expense("30")
        let reimbursement = try fixture.event(.debtPrincipal, amount: "25")
        let components = try [
            #require(income.components.first), #require(expense.components.first),
            #require(reimbursement.components.first),
        ]
        let purposes: [BusinessPurpose] = [.income, .expense, .reimbursement]
        let allocations = try zip(components, purposes).map { component, purpose in
            try BusinessAllocation(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                definition: .init(purpose: purpose, share: component.amount))
        }
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let tax = try ManualTaxRule(
            metadata: base.metadata, name: "User rate", effective: period, method: .rate(ExactDecimal("0.25")))
        let read = BusinessCalculationRead(
            source: try fixture.source([income, expense, reimbursement]), period: period,
            allocations: allocations, taxes: [.init(rule: tax, base: .positiveProfit)])
        let result = try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        #expect(result.value?.income.value == (try ExactRational(ExactDecimal("40"))))
        #expect(result.value?.profit.value == (try ExactRational(ExactDecimal("10"))))
        #expect(result.value?.estimatedTax.value == (try ExactRational(ExactDecimal("2.5"))))
        #expect(result.value?.afterTax.value == (try ExactRational(ExactDecimal("7.5"))))
        #expect(result.value?.reimbursements.value == (try ExactRational(ExactDecimal("25"))))
    }
    @Test func multipleAllocationsCannotCoverOneActualTwice() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try base.expense("40")
        let component = try #require(event.components.first)
        let allocations = try (0..<2).map { _ in
            try BusinessAllocation(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                definition: .init(purpose: .expense, share: Money("30", currency: .usd)))
        }
        let read = BusinessCalculationRead(
            source: try fixture.source([event]), period: try .init(start: base.day, end: base.day),
            allocations: allocations)
        #expect(throws: DomainValidationError.outOfRange("business actual shares")) {
            try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        }
    }
}

extension BusinessBoundaryTests {
    @Test func everyClientReferenceMustResolve() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try fixture.event(.income, amount: "100")
        let component = try #require(event.components.first)
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
        let first = try BusinessAllocation(
            metadata: base.metadata, component: ref,
            definition: .init(purpose: .income, share: Money("50", currency: .usd)))
        let second = try BusinessAllocation(
            metadata: base.metadata, component: ref,
            client: .init(spaceID: base.metadata.spaceID, id: EntityID<Counterparty>()),
            definition: .init(purpose: .income, share: Money("50", currency: .usd)))
        let read = BusinessCalculationRead(
            source: try fixture.source([event]), period: try .init(start: base.day, end: base.day),
            allocations: [first, second])
        #expect(throws: DomainValidationError.missingReference("business client")) {
            try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        }
    }
}

extension BusinessBoundaryTests {
    @Test func nativeAllocationCapUsesAcceptedConversion() throws {
        let base = try FinancialEngineFixture()
        let unit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: base.account.id), currency: .eur
        )
        let component = try EventComponent(
            metadata: base.metadata, purpose: .expense, amount: Money("32", currency: .eur))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: base.metadata, component: ref, unit: unit, amount: Money("-32", currency: .eur))
        let accepted = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: .init(source: "Accepted synthetic conversion", date: base.day))
        let market = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("1"), provenance: accepted.provenance)
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [accepted])))
        let source = try FinancialLedgerRead(
            context: .init(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, rates: [market]),
            ledger: .init(spaceID: base.metadata.spaceID, accounts: [base.account], units: [unit], events: [event]))
        let allocation = try BusinessAllocation(
            metadata: base.metadata, component: ref,
            definition: .init(purpose: .expense, share: Money("40", currency: .usd)))
        let result = try LifeCalculationEngine.business(
            .init(
                source: source, period: .init(start: base.day, end: base.day),
                allocations: [allocation]), currentReadBasis: base.basis)
        #expect(result.value?.expenses.value == (try ExactRational(ExactDecimal("40"))))
    }
}

extension BusinessBoundaryTests {
    @Test func futureActualIsRetainedButExcludedFromCurrentProfit() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try fixture.event(.income, amount: "100", on: base.day.adding(days: 1))
        let component = try #require(event.components.first)
        let allocation = try BusinessAllocation(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
            definition: .init(purpose: .income, share: component.amount))
        let read = BusinessCalculationRead(
            source: try fixture.source([event]), period: try .init(start: base.day, end: base.day),
            allocations: [allocation])
        let result = try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        #expect(result.value?.profit.value == .zero)
        #expect(result.value?.read == read)
        #expect(result.gaps.isEmpty)
    }
}

extension BusinessBoundaryTests {
    @Test func futureActualStillHasOneGlobalAllocationCap() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try fixture.event(.income, amount: "100", on: base.day.adding(days: 1))
        let component = try #require(event.components.first)
        let allocations = try (0..<2).map { _ in
            try BusinessAllocation(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                definition: .init(purpose: .income, share: Money("70", currency: .usd)))
        }
        let read = BusinessCalculationRead(
            source: try fixture.source([event]), period: try .init(start: base.day, end: base.day),
            allocations: allocations)
        #expect(throws: DomainValidationError.outOfRange("business actual shares")) {
            try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        }
    }
}

extension BusinessBoundaryTests {
    @Test(arguments: [false, true])
    func acceptedClaimRateIsSelectedOnActualDate(_ inverse: Bool) throws {
        let base = try FinancialEngineFixture()
        let later = try base.day.adding(days: 1)
        let unit = try AccountUnit(metadata: base.metadata, account: base.unit.account, currency: .eur)
        let component = try EventComponent(
            metadata: base.metadata, purpose: .expense, amount: Money("32", currency: .eur))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: base.metadata, component: ref, unit: unit, amount: Money("-32", currency: .eur))
        let accepted = try ExchangeRateBasis(
            pair: inverse ? .init(source: .eur, destination: .usd) : .init(source: .usd, destination: .eur),
            rate: ExactDecimal(inverse ? "1.25" : "0.8"),
            provenance: .init(source: "Accepted synthetic conversion", date: base.day))
        let laterRate = try ExchangeRateBasis(
            pair: inverse ? .init(source: .usd, destination: .eur) : .init(source: .eur, destination: .usd),
            rate: .one, provenance: .init(source: "Later synthetic observation", date: later))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(conversionRates: [accepted])))
        let source = try FinancialLedgerRead(
            context: .init(basis: base.basis, cutoff: later, reportingCurrency: .usd, rates: [laterRate]),
            ledger: .init(spaceID: base.metadata.spaceID, accounts: [base.account], units: [unit], events: [event]))
        let allocation = try BusinessAllocation(
            metadata: base.metadata, component: ref,
            definition: .init(purpose: .expense, share: Money("40", currency: .usd)))
        let result = try LifeCalculationEngine.business(
            .init(source: source, period: .init(start: base.day, end: later), allocations: [allocation]),
            currentReadBasis: base.basis)
        #expect(result.value?.expenses.value == (try ExactRational(ExactDecimal("40"))))
    }
}
