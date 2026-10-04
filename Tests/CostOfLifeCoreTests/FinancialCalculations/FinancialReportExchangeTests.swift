import CostOfLifeCore
import Testing

@Suite struct FinancialReportExchangeTests {
    @Test func acceptedInverseDefinesSharesWhileMissingReportingFXStaysUnknown() throws {
        let base = try FinancialEngineFixture()
        let account = try Account(metadata: base.metadata, name: "Synthetic foreign bank", type: .bank)
        let unit = try AccountUnit(
            metadata: base.metadata,
            account: .init(spaceID: base.metadata.spaceID, id: account.id), currency: .eur)
        let part = try EventComponent(
            metadata: base.metadata, purpose: .transferPrincipal, amount: Money("10", currency: .usd))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: part.id)
        let outgoing = try AccountMovement(
            metadata: base.metadata, component: ref, unit: base.unit, amount: Money("-10", currency: .usd))
        let incoming = try AccountMovement(
            metadata: base.metadata, component: ref, unit: unit, amount: Money("8", currency: .eur))
        let accepted = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: .init(source: "Synthetic accepted conversion", date: base.day))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(
                components: [part], movements: [outgoing, incoming], annotations: .init(conversionRates: [accepted])))
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account, account], units: [base.unit, unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let query = FinancialReportQuery(period: try .init(start: base.day, end: base.day))
        let partial = try FinancialReportEngine.calculate(
            .init(source: .init(context: context, ledger: ledger), query: query), currentReadBasis: base.basis)
        #expect(partial.coverage != .complete)
        #expect(partial.value?.rows.count == 2)
        #expect(partial.value?.totals.cashOutflow.value == (try ExactRational(ExactDecimal("10"))))
        #expect(
            partial.value?.rows.first(where: {
                $0.accounts.contains(.init(spaceID: base.metadata.spaceID, id: account.id))
            })?.cashInflow == nil)
        let completeContext = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day, reportingCurrency: .usd, rates: [accepted])
        let complete = try FinancialReportEngine.calculate(
            .init(source: .init(context: completeContext, ledger: ledger), query: query), currentReadBasis: base.basis)
        #expect(complete.coverage == .complete)
        #expect(complete.value?.totals.netCashFlow.value == .zero)
    }
}
