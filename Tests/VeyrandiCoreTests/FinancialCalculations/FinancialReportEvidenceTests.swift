import Testing
import VeyrandiCore

@Suite struct FinancialReportEvidenceTests {
    @Test func ledgerCaptureRetainsAccountUnitOpeningAndMovementRevisions() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("20")
        let counterparty = try Counterparty(metadata: base.metadata, name: "Synthetic client", roles: [.client])
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event], catalog: .init(counterparties: [counterparty]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day)))
        let result = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        let report = try #require(result.value)
        #expect(report.read == read)
        let captured = Set(result.context.inputs.map(\.reference))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: base.account.id))))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: base.unit.id))))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: base.opening.id))))
        let movement = try #require(event.movements.first)
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: movement.id))))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: counterparty.id))))
        let opening = try #require(
            result.context.inputs.first {
                $0.reference == EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: base.opening.id))
            })
        #expect(opening.values.contains(.money(name: "amount", value: base.opening.amount)))
        #expect(opening.values.contains(.date(name: "date", value: base.opening.date)))
    }

    @Test func comparisonRetainsDifferentAsOfExchangeContexts() throws {
        let base = try FinancialEngineFixture()
        let later = try base.day.adding(days: 1)
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [base.expense("10"), base.expense("10", on: later)])
        let first = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Synthetic first observation", date: base.day))
        let second = try ExchangeRateBasis(
            pair: first.pair, rate: ExactDecimal("1"),
            provenance: .init(source: "Synthetic second observation", date: later))
        let oldContext = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day, reportingCurrency: .eur, rates: [first])
        let newContext = try FinancialCalculationContext(
            basis: base.basis, cutoff: later, reportingCurrency: .eur, rates: [second])
        let previousQuery = FinancialReportQuery(period: try .init(start: base.day, end: base.day))
        let currentQuery = FinancialReportQuery(period: try .init(start: later, end: later))
        let previous = try FinancialReportEngine.calculate(
            .init(source: .init(context: oldContext, ledger: ledger), query: previousQuery),
            currentReadBasis: base.basis)
        let current = try FinancialReportEngine.calculate(
            .init(source: .init(context: newContext, ledger: ledger), query: currentQuery),
            currentReadBasis: base.basis)
        let comparison = try FinancialReportEngine.compare(
            previous: previous, current: current, currentReadBasis: base.basis)
        #expect(comparison.value?.previousContext == previous.context)
        #expect(comparison.value?.currentContext == current.context)
        #expect(comparison.value?.change.value == (try ExactRational(ExactDecimal("5"))))
    }
}
