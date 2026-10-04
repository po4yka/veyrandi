import CostOfLifeCore
import Testing

struct ForecastTransferCoverageTests {
    @Test func ownAccountTransferCannotSettleAPayableObligation() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let other = try Account(metadata: fixture.metadata, name: "Other cash", type: .cash)
        let destination = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: other.id), currency: .usd)
        let money = try Money("100", currency: .usd)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .transferPrincipal, amount: money)
        let componentRef = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let debit = try AccountMovement(
            metadata: fixture.metadata, component: componentRef, unit: fixture.unit, amount: money.negated())
        let credit = try AccountMovement(
            metadata: fixture.metadata, component: componentRef, unit: destination, amount: money)
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: DateRoles(financialDate: tomorrow),
            content: LedgerEventContent(components: [component], movements: [debit, credit]))
        let obligation = try Obligation(
            metadata: fixture.metadata, terms: ObligationTerms(direction: .payable, due: money, dueDate: tomorrow))
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: fixture.metadata.spaceID, id: obligation.id),
            actualComponent: componentRef, amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = ForecastRecords()
        records.units = [fixture.unit, destination]
        records.startingBalances[fixture.reference] = .anchored(try Money("1000", currency: .usd))
        records.startingBalances[.init(spaceID: fixture.metadata.spaceID, id: destination.id)] = .anchored(
            Money(.zero, currency: .usd))
        records.events = [event]
        records.obligations = [obligation]
        records.coverage = [coverage]
        let read = try ForecastRead(
            basis: fixture.basis, cutoff: fixture.day, horizon: FinancialDateRange(start: tomorrow, end: tomorrow),
            reportingCurrency: .usd, records: records)
        #expect(throws: DomainValidationError.invalidValue("coverage actual direction")) {
            try ForecastRun.evaluate(read: read, currentReadBasis: fixture.basis)
        }
    }
}
