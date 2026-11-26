import Testing
import VeyrandiCore

@Suite struct ReportContextScaleTests {
    private let eventCount = 2_000

    private func report(contexts selected: Bool) throws -> FinancialReport {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let context = try Context(metadata: base.metadata, definition: .init(name: "Trip", kind: .trip))
        let events = try (0..<eventCount).map { _ in try base.expense("10") }
        let links = try events.enumerated().map { index, event in
            try ContextLink(
                metadata: base.metadata, context: .init(spaceID: space, id: context.id),
                target: .event(.init(spaceID: space, id: event.id)),
                attribution: index.isMultiple(of: 2) ? .fullReference : .apportioned(Money("4", currency: .usd)))
        }
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account], units: [base.unit], openings: [base.opening], events: events)
        let ledgerContext = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        var selection = FinancialReportSelection()
        if selected { selection.contexts = [.init(spaceID: space, id: context.id)] }
        let read = FinancialReportRead(
            source: try .init(context: ledgerContext, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day), selection: selection),
            associations: .init(contexts: [context], contextLinks: links))
        let result = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        return try #require(result.value)
    }

    @Test(.timeLimit(.minutes(1))) func manyContextSharesValidateAndApportionExactly() throws {
        let report = try report(contexts: true)
        #expect(report.rows.count == eventCount)
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal(String(eventCount / 2 * 14)))))
        let unselected = try self.report(contexts: false)
        #expect(unselected.totals.netSpending.value == (try ExactRational(ExactDecimal(String(eventCount * 10)))))
    }
}
