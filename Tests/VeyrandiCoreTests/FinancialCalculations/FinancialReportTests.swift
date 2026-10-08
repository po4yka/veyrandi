import Testing
import VeyrandiCore

@Suite struct FinancialReportTests {
    @Test func selectedRowsAndTotalsShareTheSameActuals() throws {
        let base = try FinancialEngineFixture()
        let expense = try base.expense("120")
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [expense])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day)))
        let result = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        #expect(result.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("120"))))
        let sources = try #require(result.value).drillDown
        #expect(sources.count == 1)
        #expect(sources.first?.original == (try Money("120", currency: .usd)))
        #expect(sources.first?.share == .one)
    }

    @Test func anExcludedExpenseHasNoRowAndNoGapButStillMovesTheBalance() throws {
        let base = try FinancialEngineFixture()
        let included = try base.expense("30")
        let plain = try base.expense("120")
        let excluded = try LedgerEvent(
            id: plain.id, metadata: plain.metadata, dates: plain.dates,
            content: .init(
                components: plain.components, movements: plain.movements,
                annotations: .init(excludedFromReports: true)))
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [included, excluded])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day)))
        let result = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        #expect(result.coverage == .complete)
        #expect(result.value?.rows.count == 1)
        #expect(result.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("30"))))
        let balance = try ledger.balance(for: base.reference, asOf: base.day)
        #expect(balance.basis == .anchored(try Money("850", currency: .usd)))
    }

    @Test func anExcludedEventWithoutABookingDateAddsNoGap() throws {
        let base = try FinancialEngineFixture()
        let plain = try base.expense("20")
        let excluded = try LedgerEvent(
            id: plain.id, metadata: plain.metadata, dates: plain.dates,
            content: .init(
                components: plain.components, movements: plain.movements,
                annotations: .init(excludedFromReports: true)))
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [excluded])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        func calculate(_ events: LedgerBook) throws -> FinancialCalculationResult<FinancialReport> {
            try FinancialReportEngine.calculate(
                .init(
                    source: try .init(context: context, ledger: events),
                    query: .init(period: try .init(start: base.day, end: base.day), dateBasis: .bankBooking)),
                currentReadBasis: base.basis)
        }
        #expect(try calculate(ledger).coverage == .complete)
        let visible = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [plain])
        #expect(try calculate(visible).coverage != .complete)
    }

    @Test func reportAssociationsRejectATagInheritedFromTheEvent() throws {
        let base = try FinancialEngineFixture()
        let expense = try base.expense("120")
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [expense])
        let tag = try VeyrandiCore.Tag(metadata: base.metadata, name: "Trip")
        let tagRef = ScopedReference<VeyrandiCore.Tag>(spaceID: base.metadata.spaceID, id: tag.id)
        let component = try #require(expense.components.first)
        func calculate(_ targets: [ClassificationTarget]) throws {
            let links = try targets.map { try TagLink(target: $0, tag: tagRef) }
            let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
            let read = FinancialReportRead(
                source: try .init(context: context, ledger: ledger),
                query: .init(period: try .init(start: base.day, end: base.day)),
                associations: .init(tags: [tag], tagLinks: links))
            _ = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        }
        let space = base.metadata.spaceID
        let eventTarget = ClassificationTarget.event(.init(spaceID: space, id: expense.id))
        let componentTarget = ClassificationTarget.component(.init(spaceID: space, id: component.id))
        try calculate([eventTarget])
        #expect(throws: DomainValidationError.invalidValue("inherited tag link")) {
            try calculate([eventTarget, componentTarget])
        }
    }
}
