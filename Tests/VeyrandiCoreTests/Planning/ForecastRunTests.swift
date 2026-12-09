import Foundation
import Testing
import VeyrandiCore

struct ForecastRunTests {
    @Test func unknownAssumptionRetainsBothAmountAndDateGaps() throws {
        let basis = try executionBasis()
        var records = ForecastRecords()
        let assumption = try ForecastAssumption(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)), money: nil,
            date: nil)
        records.assumptions = [assumption]
        let read = try ForecastRead(
            basis: basis, cutoff: executionDay(),
            horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)), reportingCurrency: .eur,
            records: records)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: basis)
        #expect(run.gaps.count == 2)
    }
    @Test func acceptedCoverageBeyondHorizonRetainsGap() throws {
        let read = try coveredForecastRead(paymentDay: 8)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: read.basis)
        #expect(!run.isComplete)
        #expect(
            run.gaps.contains {
                if case .coveredOutsideHorizon = $0 { return true }; return false
            })
    }

    @Test func unpaidObligationReplacesAssumptionAndPaidPartUsesActualOnce() throws {
        let read = try coveredForecastRead()
        let basis = read.basis
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: basis)
        #expect(run.isComplete)
        #expect(run.flows.count == 2)
        #expect(run.reportingPath.points.last?.balance == MoneyCalculations.quantity(try Money("100", currency: .eur)))
    }
}

func coveredForecastRead(paymentDay: Int = 5, end: Int = 7) throws -> ForecastRead {
    let basis = try executionBasis()
    var funding = try fundedRecords(basis: basis, cash: "1000", assigned: "300")
    let unit = try #require(funding.units.first)
    let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
    let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("300", currency: .eur))
    let actual = ScopedReference(spaceID: basis.spaceID, id: component.id)
    let movement = try AccountMovement(
        metadata: metadata, component: actual, unit: unit, amount: Money("-300", currency: .eur))
    let event = try LedgerEvent(
        metadata: metadata,
        dates: DateRoles(financialDate: executionDay(paymentDay), recordedAt: Date(timeIntervalSince1970: 0)),
        content: LedgerEventContent(components: [component], movements: [movement]))
    funding.events = [event]
    let obligation = try Obligation(
        metadata: metadata,
        terms: ObligationTerms(
            direction: .payable, due: Money("900", currency: .eur), dueDate: executionDay(5)))
    let reference = ScopedReference(spaceID: basis.spaceID, id: obligation.id)
    var records = ForecastRecords()
    records.accounts = funding.accounts
    records.units = funding.units
    records.startingBalances = funding.balances
    records.events = [event]
    records.obligations = [obligation]
    let coverage = try PaidCoverage(
        metadata: metadata, obligation: reference, actualComponent: actual,
        amounts: CoverageAmounts(
            obligationMoney: Money("300", currency: .eur), actualMoney: Money("300", currency: .eur)))
    records.coverage = [coverage]
    let assumption = try ForecastAssumption(
        metadata: metadata, money: Money("-900", currency: .eur), date: executionDay(paymentDay),
        replacedBy: reference)
    records.assumptions = [assumption]
    return try ForecastRead(
        basis: basis, cutoff: executionDay(),
        horizon: FinancialDateRange(start: executionDay(), end: executionDay(end)),
        reportingCurrency: .eur, records: records)
}
