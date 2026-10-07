import Foundation
import Testing
import VeyrandiCore

struct FinancialEngineReadContractTests {
    private struct Supplied {
        let account: Account
        let unit: AccountUnit
        let event: LedgerEvent
    }

    private func supplied(_ fixture: FinancialEngineFixture) throws -> Supplied {
        let account = try Account(metadata: fixture.metadata, name: "Supplied", type: .cash)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: .usd)
        return Supplied(account: account, unit: unit, event: try fixture.expense("5"))
    }

    @Test func aFundingReadReplacesLedgerOwnedCollectionsAndKeepsCallerOwnedOnes() throws {
        let fixture = try FinancialEngineFixture()
        let ledgerEvent = try fixture.expense("300")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [ledgerEvent])
        let read = try fixture.read(ledger: ledger)
        let extra = try supplied(fixture)
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Trip",
            definition: FundingDefinition(
                purpose: .goal, target: Money("100", currency: .usd), policy: .amountByDate(fixture.day)))
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: .init(spaceID: fixture.metadata.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("10", currency: .usd)))
        var records = FundingRecords()
        records.accounts = [extra.account]
        records.units = [extra.unit]
        records.events = [extra.event]
        records.balances[fixture.reference] = .anchored(try Money("999", currency: .usd))
        records.targets = [target]
        records.allocations = [allocation]
        let funding = try read.fundingRead(cutoff: fixture.day, reportingCurrency: .usd, records: records)
        #expect(funding.records.accounts == ledger.accounts)
        #expect(funding.records.units == ledger.units)
        #expect(funding.records.events == ledger.events)
        #expect(funding.records.balances[fixture.reference] == .anchored(try Money("700", currency: .usd)))
        #expect(funding.records.targets == [target])
        #expect(funding.records.allocations == [allocation])
    }

    @Test func aForecastReadReplacesLedgerOwnedCollectionsAndKeepsCallerOwnedOnes() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let ledgerEvent = try fixture.expense("300", on: tomorrow)
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [ledgerEvent])
        let read = try fixture.read(ledger: ledger)
        let extra = try supplied(fixture)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .payable, due: Money("900", currency: .usd), dueDate: tomorrow))
        let assumption = try ForecastAssumption(
            metadata: fixture.metadata, money: Money("-50", currency: .usd), date: tomorrow)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "ECB", date: fixture.day))
        var records = ForecastRecords()
        records.units = [extra.unit]
        records.events = [extra.event]
        records.startingBalances[fixture.reference] = .anchored(try Money("999", currency: .usd))
        records.obligations = [obligation]
        records.assumptions = [assumption]
        records.rates = [rate]
        let forecast = try read.forecastRead(
            cutoff: fixture.day, horizon: FinancialDateRange(start: tomorrow, end: tomorrow),
            reportingCurrency: .usd, records: records)
        #expect(forecast.records.units == ledger.units)
        #expect(forecast.records.events == ledger.events)
        #expect(forecast.records.startingBalances[fixture.reference] == .anchored(try Money("1000", currency: .usd)))
        #expect(forecast.records.obligations == [obligation])
        #expect(forecast.records.assumptions == [assumption])
        #expect(forecast.records.rates == [rate])
    }

    private func result(
        generation: Revision, gaps: [String] = []
    ) throws -> (FinancialCalculationResult<ExactQuantity>, FinancialEngineFixture) {
        let fixture = try FinancialEngineFixture()
        let basis = try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal, storeID: fixture.basis.storeID,
            storeGeneration: generation, accessRevision: fixture.basis.accessRevision)
        let context = try FinancialCalculationContext(basis: basis, cutoff: fixture.day, reportingCurrency: .usd)
        let value = ExactQuantity(value: .one, unit: .money(.usd))
        return (
            try FinancialCalculationResult(context: context, formula: "Projection", value: value, gaps: gaps), fixture
        )
    }

    private func basis(_ fixture: FinancialEngineFixture, generation: Revision) throws -> CalculationReadBasis {
        try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal, storeID: fixture.basis.storeID,
            storeGeneration: generation, accessRevision: fixture.basis.accessRevision)
    }

    @Test func aStaleResultCannotBeProjectedIntoAnInputField() throws {
        let (stale, fixture) = try result(generation: Revision(5))
        let current = try basis(fixture, generation: Revision(7))
        #expect(throws: DomainValidationError.conflict) {
            try stale.inputValue(name: "amount", currentReadBasis: current)
        }
    }

    @Test func aCurrentCompleteResultProjectsToTheSameExactValue() throws {
        let (current, fixture) = try result(generation: Revision(5))
        let projected = try current.inputValue(
            name: "amount", currentReadBasis: basis(fixture, generation: Revision(5)))
        #expect(projected == .exact(name: "amount", value: ExactQuantity(value: .one, unit: .money(.usd))))
    }

    @Test func aCurrentPartialResultStillProjectsToAMissingField() throws {
        let (partial, fixture) = try result(generation: Revision(5), gaps: ["Unknown cost"])
        let projected = try partial.inputValue(
            name: "amount", currentReadBasis: basis(fixture, generation: Revision(5)))
        #expect(projected == .missing(name: "amount", reason: "Unknown cost"))
    }
}
