import CostOfLifeCore
import Testing

@Suite struct FinancialReportCashFlowTests {
    @Test func balancedPrincipalHasCashSidesWithoutConsumption() throws {
        let base = try FinancialEngineFixture()
        let card = try Account(metadata: base.metadata, name: "Synthetic credit", type: .credit)
        let unit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: card.id), currency: .usd)
        let part = try EventComponent(
            metadata: base.metadata, purpose: .debtPrincipal, amount: Money("40", currency: .usd))
        let reference = ScopedReference(spaceID: base.metadata.spaceID, id: part.id)
        let paid = try AccountMovement(
            metadata: base.metadata, component: reference, unit: base.unit, amount: Money("-40", currency: .usd))
        let received = try AccountMovement(
            metadata: base.metadata, component: reference, unit: unit, amount: Money("40", currency: .usd))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(components: [part], movements: [paid, received]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(
            context: context,
            ledger: .init(
                spaceID: base.metadata.spaceID,
                accounts: [base.account, card], units: [base.unit, unit], openings: [base.opening], events: [event]))
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let global = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period)), currentReadBasis: base.basis)
        let report = try #require(global.value)
        #expect(report.totals.netSpending.value == .zero)
        #expect(report.totals.netCashFlow.value == .zero)
        #expect(report.totals.cashInflow.value == (try ExactRational(ExactDecimal("40"))))
        #expect(report.totals.cashOutflow.value == (try ExactRational(ExactDecimal("40"))))
        var selection = FinancialReportSelection()
        selection.accounts = [base.referenceAccount]
        let selected = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period, selection: selection)), currentReadBasis: base.basis)
        let cash = try #require(selected.value)
        #expect(cash.totals.netSpending.value == .zero)
        #expect(cash.totals.netCashFlow.value == (try ExactRational(ExactDecimal("-40"))))
        #expect(try cash.rows.first?.cashFlow?.value == ExactRational(ExactDecimal("-40")))
        #expect(try cash.grouped(by: .account).first?.netCashFlow == cash.totals.netCashFlow)
        #expect(cash.read.query == selected.value?.query)
    }
}

private extension FinancialEngineFixture {
    var referenceAccount: ScopedReference<Account> { .init(spaceID: metadata.spaceID, id: account.id) }
}
