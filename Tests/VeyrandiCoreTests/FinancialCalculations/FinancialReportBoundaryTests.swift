import Testing
import VeyrandiCore

@Suite struct FinancialReportBoundaryTests {
    @Test func missingBankDateAndEmptySelectionsHaveDifferentCoverage() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("10")
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(context: context, ledger: book)
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let missing = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period, dateBasis: .bankBooking)),
            currentReadBasis: base.basis)
        #expect(missing.coverage != .complete)
        #expect(missing.value?.totals.savingsRate == nil)
        var selection = FinancialReportSelection()
        selection.purposes = [.income]
        let empty = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period, selection: selection)),
            currentReadBasis: base.basis)
        #expect(empty.coverage == .complete)
        #expect(empty.value?.rows.isEmpty == true)
    }
    @Test func unknownExchangeRateKeepsTheRowAndCoverageGap() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("10")
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .eur)
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: book),
                query: .init(period: .init(start: base.day, end: base.day))), currentReadBasis: base.basis)
        #expect(result.value?.rows.count == 1)
        #expect(result.value?.rows.first?.value == nil)
        #expect(result.coverage != .complete)
    }
    @Test func categoryDescendantsFilterSplitsBeforeGrouping() throws {
        let base = try FinancialEngineFixture()
        let original = try base.expense("100")
        let component = try #require(original.components.first)
        let parent = try Category(metadata: base.metadata, name: "Parent", color: .housing)
        let child = try Category(
            metadata: base.metadata, name: "Child", parent: .init(spaceID: base.metadata.spaceID, id: parent.id),
            color: .housing)
        let selected = try ClassificationSplit(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
            amount: Money("40", currency: .usd), category: .init(spaceID: base.metadata.spaceID, id: child.id))
        let other = try ClassificationSplit(
            metadata: base.metadata, component: selected.component, amount: Money("60", currency: .usd))
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements, classifications: [selected, other]))
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event], catalog: .init(categories: [parent, child]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        var selection = FinancialReportSelection()
        selection.categories = [.init(spaceID: base.metadata.spaceID, id: parent.id)]
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: book),
                query: .init(period: .init(start: base.day, end: base.day), selection: selection)),
            currentReadBasis: base.basis)
        let report = try #require(result.value)
        #expect(report.rows.count == 1)
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal("40"))))
        #expect(try report.grouped(by: .category).first?.netSpending == report.totals.netSpending)
    }
    @Test func periodComparisonHasNoPercentageFromZero() throws {
        let base = try FinancialEngineFixture()
        let end = try base.day.adding(days: 1)
        let event = try base.expense("120", on: end)
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: end, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(context: context, ledger: book)
        let old = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: .init(start: base.day, end: base.day))),
            currentReadBasis: base.basis)
        let next = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: .init(start: end, end: end))), currentReadBasis: base.basis)
        let result = try FinancialReportEngine.compare(previous: old, current: next, currentReadBasis: base.basis)
        #expect(result.value?.relativeChange == nil)
        #expect(result.value?.change.value == (try ExactRational(ExactDecimal("120"))))
        #expect(result.value?.sameDuration == true)
    }
}

extension FinancialReportBoundaryTests {
    @Test func anUnselectedMissingDateCannotChangeCoverage() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let expense = try base.expense("20")
        let dated = try LedgerEvent(
            id: expense.id, metadata: expense.metadata,
            dates: .init(financialDate: base.day, bank: .init(booking: base.day)), content: expense.content)
        let accounts = fixture.read.funding.records.accounts
        let units = fixture.read.funding.records.units
        let unrelated = try #require(fixture.read.funding.records.events.first)
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: accounts, units: units,
            openings: [base.opening], events: [dated, unrelated])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        var selected = FinancialReportSelection()
        selected.accounts = [.init(spaceID: base.metadata.spaceID, id: base.account.id)]
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: ledger),
                query: .init(
                    period: .init(start: base.day, end: base.day), dateBasis: .bankBooking, selection: selected)),
            currentReadBasis: base.basis)
        #expect(result.coverage == .complete)
        #expect(result.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("20"))))
    }
}

/// Selection and date rules of the report, each pinned by a worked example.
extension FinancialReportBoundaryTests {
    private func report(
        _ events: [LedgerEvent], base: FinancialEngineFixture, period: ClosedRange<Int> = 0...0,
        cutoff: Int = 5, dateBasis: LedgerDateBasis = .financial, selection: FinancialReportSelection = .init(),
        associations: FinancialReportAssociations = .init(), catalog: LedgerCatalog = .init()
    ) throws -> FinancialCalculationResult<FinancialReport> {
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events, catalog: catalog)
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: cutoff), reportingCurrency: .usd)
        return try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: book),
                query: .init(
                    period: .init(
                        start: base.day.adding(days: period.lowerBound), end: base.day.adding(days: period.upperBound)),
                    dateBasis: dateBasis, selection: selection),
                associations: associations),
            currentReadBasis: base.basis)
    }

    /// An event with four different dates: financial day 0, local event day 1, bank booking day 2, bank value day 3.
    @Test(
        "Each date basis puts the event on its own day",
        arguments: [
            (LedgerDateBasis.financial, 0), (.eventLocal, 1), (.bankBooking, 2), (.bankValue, 3),
        ])
    func eachDateBasisSelectsItsOwnDay(basis: LedgerDateBasis, day: Int) throws {
        let base = try FinancialEngineFixture()
        let expense = try base.expense("10")
        let event = try LedgerEvent(
            id: expense.id, metadata: expense.metadata,
            dates: .init(
                financialDate: base.day, event: .init(date: base.day.adding(days: 1)),
                bank: .init(booking: base.day.adding(days: 2), value: base.day.adding(days: 3))),
            content: expense.content)
        for offset in 0...3 {
            let rows = try report([event], base: base, period: offset...offset, dateBasis: basis).value?.rows.count
            #expect(rows == (offset == day ? 1 : 0), "basis \(basis) on day \(offset)")
        }
    }

    /// Income 1000, expense 400, fee 5 and refund 50: selecting one purpose keeps only its rows.
    @Test(
        "A purpose selection keeps only that purpose",
        arguments: [(ComponentPurpose.expense, "400"), (.income, "1000"), (.fee, "5"), (.refund, "50")])
    func aPurposeSelectionKeepsOnlyThatPurpose(purpose: ComponentPurpose, amount: String) throws {
        let fixture = try LifeCalculationFixture()
        let events = [
            try fixture.event(.expense, amount: "400"), try fixture.event(.income, amount: "1000"),
            try fixture.event(.fee, amount: "5"), try fixture.event(.refund, amount: "50"),
        ]
        var selection = FinancialReportSelection()
        selection.purposes = [purpose]
        let rows = try #require(
            try report(events, base: fixture.base, selection: selection).value?.rows)
        #expect(rows.count == 1)
        #expect(rows.first?.purpose == purpose)
        #expect(rows.first?.original == (try Money(amount, currency: .usd)))
    }

    private struct TaggedEvent {
        let base: FinancialEngineFixture
        let event: LedgerEvent
        let tags: [VeyrandiCore.Tag]
        let links: [TagLink]

        /// A 100 component with splits of 40 and 60. The first tag marks the event, the second the component,
        /// the third the 40 split, and the fourth nothing.
        init() throws {
            base = try FinancialEngineFixture()
            let space = base.metadata.spaceID
            let original = try base.expense("100")
            let component = try #require(original.components.first)
            let ref = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            let small = try ClassificationSplit(
                metadata: base.metadata, component: ref, amount: Money("40", currency: .usd))
            let large = try ClassificationSplit(
                metadata: base.metadata, component: ref, amount: Money("60", currency: .usd))
            event = try LedgerEvent(
                id: original.id, metadata: original.metadata, dates: original.dates,
                content: .init(
                    components: original.components, movements: original.movements, classifications: [small, large]))
            let metadata = base.metadata
            let made = try ["Event", "Component", "Split", "Unused"].map {
                try VeyrandiCore.Tag(metadata: metadata, name: $0)
            }
            let refs = made.map { ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: $0.id) }
            tags = made
            links = [
                try TagLink(target: .event(.init(spaceID: space, id: original.id)), tag: refs[0]),
                try TagLink(target: .component(ref), tag: refs[1]),
                try TagLink(target: .split(.init(spaceID: space, id: small.id)), tag: refs[2]),
            ]
        }

        func report(selecting index: Int) throws -> FinancialReport {
            var selection = FinancialReportSelection()
            selection.tags = [.init(spaceID: base.metadata.spaceID, id: tags[index].id)]
            let book = try LedgerBook(
                spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
                openings: [base.opening], events: [event])
            let result = try FinancialReportEngine.calculate(
                .init(
                    source: .init(
                        context: try .init(basis: base.basis, cutoff: base.day, reportingCurrency: .usd), ledger: book),
                    query: .init(period: .init(start: base.day, end: base.day), selection: selection),
                    associations: .init(tags: tags, tagLinks: links)),
                currentReadBasis: base.basis)
            return try #require(result.value)
        }
    }

    @Test(
        "A tag on the event, component or split selects the matching rows",
        arguments: [(0, 2, "100"), (1, 2, "100"), (2, 1, "40"), (3, 0, "0")])
    func aTagSelectsThroughEveryLinkKind(tag: Int, rows: Int, spending: String) throws {
        let report = try TaggedEvent().report(selecting: tag)
        #expect(report.rows.count == rows)
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal(spending))))
    }

    @Test("Descendants of a selected category count only when the selection asks for them")
    func descendantsFollowTheSelectionFlag() throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let original = try base.expense("100")
        let component = try #require(original.components.first)
        let parent = try Category(metadata: base.metadata, name: "Parent", color: .housing)
        let child = try Category(
            metadata: base.metadata, name: "Child", parent: .init(spaceID: space, id: parent.id), color: .housing)
        let split = try ClassificationSplit(
            metadata: base.metadata, component: .init(spaceID: space, id: component.id),
            amount: Money("100", currency: .usd), category: .init(spaceID: space, id: child.id))
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(components: original.components, movements: original.movements, classifications: [split]))
        for (includeDescendants, rows) in [(true, 1), (false, 0)] {
            var selection = FinancialReportSelection()
            selection.categories = [.init(spaceID: space, id: parent.id)]
            selection.includeDescendants = includeDescendants
            let result = try report(
                [event], base: base, selection: selection, catalog: .init(categories: [parent, child]))
            #expect(result.value?.rows.count == rows, "includeDescendants \(includeDescendants)")
        }
    }
}
