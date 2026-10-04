import CostOfLifeCore
import Testing

struct FinancialForecastIntegrationTests {
    @Test func forecastUsesAcceptedLedgerCashAndReplacesThePaidStageOnce() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let event = try fixture.expense("300", on: tomorrow)
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let captured = try fixture.read(ledger: ledger)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .payable, due: Money("900", currency: .usd), dueDate: tomorrow))
        let reference = ScopedReference<Obligation>(spaceID: fixture.metadata.spaceID, id: obligation.id)
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: reference,
            actualComponent: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            amounts: CoverageAmounts(
                obligationMoney: Money("300", currency: .usd), actualMoney: Money("300", currency: .usd)))
        let assumption = try ForecastAssumption(
            metadata: fixture.metadata, money: Money("-900", currency: .usd), date: tomorrow, replacedBy: reference)
        var records = ForecastRecords()
        records.units = [fixture.unit]
        records.startingBalances[fixture.reference] = .anchored(try Money("999", currency: .usd))
        records.obligations = [obligation]
        records.coverage = [coverage]
        records.assumptions = [assumption]
        let read = try captured.forecastRead(
            cutoff: fixture.day, horizon: FinancialDateRange(start: tomorrow, end: tomorrow),
            reportingCurrency: .usd, records: records)
        #expect(read.records.startingBalances[fixture.reference] == .anchored(try Money("1000", currency: .usd)))
        #expect(read.records.events == ledger.events)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: captured.basis)
        #expect(run.isComplete)
        #expect(run.flows.count == 2)
        #expect(run.reportingPath.points.last?.balance.value == ExactRational(try ExactDecimal("100")))
        let funding = try FundingEngine.evaluate(
            read: captured.fundingRead(cutoff: fixture.day, reportingCurrency: .usd), currentReadBasis: captured.basis)
        #expect(funding.available == (try Money("1000", currency: .usd)))
    }
}
