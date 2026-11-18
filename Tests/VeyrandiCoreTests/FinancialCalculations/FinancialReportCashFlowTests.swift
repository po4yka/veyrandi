import Testing
import VeyrandiCore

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

    // F50: a retained deposit is an expense of the account that held it, and it moves no cash.
    @Test func retainedDepositIsAnExpenseWithoutCashFlow() throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        func event(_ purpose: ComponentPurpose, _ amount: String, movement: String) throws -> LedgerEvent {
            let part = try EventComponent(
                metadata: base.metadata, purpose: purpose, amount: Money(amount, currency: .usd))
            let move = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: space, id: part.id), unit: base.unit,
                amount: Money(movement, currency: .usd))
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day),
                content: .init(components: [part], movements: [move]))
        }
        let events = [
            try event(.depositExposure, "500", movement: "-500"),
            try event(.depositReturn, "300", movement: "300"),
            try event(.retainedDeposit, "200", movement: "0"),
        ]
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(
            context: context,
            ledger: .init(
                spaceID: space, accounts: [base.account], units: [base.unit], openings: [base.opening],
                events: events))
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let result = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period)), currentReadBasis: base.basis)
        let report = try #require(result.value)
        let retained = try #require(report.rows.first { $0.purpose == .retainedDeposit })
        #expect(retained.expense)
        #expect(retained.accounts == [base.referenceAccount])
        #expect(retained.value?.value == (try ExactRational(ExactDecimal("200"))))
        #expect(try retained.cashFlow?.value == ExactRational(ExactDecimal("0")))
        // Cash left once, with the exposure, and 300 came back: the retention adds no cash flow.
        #expect(report.totals.cashOutflow.value == (try ExactRational(ExactDecimal("500"))))
        #expect(report.totals.cashInflow.value == (try ExactRational(ExactDecimal("300"))))
        #expect(report.totals.netCashFlow.value == (try ExactRational(ExactDecimal("-200"))))
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal("200"))))
    }
    /// A retention on a unit of another currency moves no money, so the report needs no rate for it.
    @Test func retainedDepositOnAForeignUnitNeedsNoRate() throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let part = try EventComponent(
            metadata: base.metadata, purpose: .retainedDeposit, amount: Money("200", currency: .eur))
        let move = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: space, id: part.id), unit: base.unit,
            amount: Money("0", currency: .usd))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(components: [part], movements: [move]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .eur)
        let source = try FinancialLedgerRead(
            context: context,
            ledger: .init(
                spaceID: space, accounts: [base.account], units: [base.unit], openings: [base.opening],
                events: [event]))
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let result = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period)), currentReadBasis: base.basis)
        let report = try #require(result.value)
        #expect(result.gaps.isEmpty)
        #expect(report.rows.first?.value?.value == (try ExactRational(ExactDecimal("200"))))
        #expect(try report.rows.first?.cashFlow?.value == .zero)
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal("200"))))
    }

    /// An empty movement list has no direction; it must not read as income and expense together.
    @Test func interestWithoutMovementsHasNoFlowKind() throws {
        let base = try FinancialEngineFixture()
        let part = try EventComponent(metadata: base.metadata, purpose: .interest, amount: Money("5", currency: .usd))
        #expect(throws: DomainValidationError.missingReference("component movement")) {
            try ReportFlow.kind(component: part, movements: [])
        }
    }
}

private extension FinancialEngineFixture {
    var referenceAccount: ScopedReference<Account> { .init(spaceID: metadata.spaceID, id: account.id) }
}
