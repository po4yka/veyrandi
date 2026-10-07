import Foundation
import Testing
import VeyrandiCore

/// Report validation and row selection stay linear in events, links, rows and categories at the
/// documented limits. The time limit is far above the linear cost and far below the quadratic cost.
@Suite struct ReportScaleTests {
    private let eventCount = 20_000

    private func calculate(
        _ base: FinancialEngineFixture, events: [LedgerEvent], categories: [VeyrandiCore.Category] = [],
        selection: FinancialReportSelection, associations: FinancialReportAssociations = .init()
    ) throws -> (report: FinancialReport, elapsed: Duration) {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events, catalog: .init(categories: categories))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day), selection: selection),
            associations: associations)
        let clock = ContinuousClock()
        var report: FinancialReport?
        let elapsed = try clock.measure {
            report = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis).value
        }
        return (try #require(report), elapsed)
    }

    @Test(.timeLimit(.minutes(1))) func selectingOneTagAmongManyTagLinksIsLinear() throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let tags = try ["Even", "Odd"].map { try VeyrandiCore.Tag(metadata: base.metadata, name: $0) }
        let events = try (0..<eventCount).map { _ in try base.expense("1") }
        let links = try events.enumerated().map { index, event in
            try TagLink(
                target: .event(.init(spaceID: space, id: event.id)), tag: .init(spaceID: space, id: tags[index % 2].id))
        }
        var selection = FinancialReportSelection()
        selection.tags = [.init(spaceID: space, id: tags[0].id)]
        let result = try calculate(
            base, events: events, selection: selection, associations: .init(tags: tags, tagLinks: links))
        #expect(result.report.rows.count == eventCount / 2)
        #expect(result.report.totals.netSpending.value == (try ExactRational(ExactDecimal("10000"))))
        #expect(result.elapsed < .seconds(30))
    }

    @Test(.timeLimit(.minutes(1))) func descendantMatchingOverADeepCategoryChainIsLinear() throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        var categories: [VeyrandiCore.Category] = [try VeyrandiCore.Category(metadata: base.metadata, name: "Root")]
        for depth in 1..<2_000 {
            categories.append(
                try VeyrandiCore.Category(
                    metadata: base.metadata, name: "Level \(depth)",
                    parent: .init(spaceID: space, id: categories[depth - 1].id)))
        }
        let leaf = try #require(categories.last)
        let events = try (0..<eventCount).map { _ in
            let event = try base.expense("1")
            let component = try #require(event.components.first)
            let split = try ClassificationSplit(
                metadata: base.metadata, component: .init(spaceID: space, id: component.id),
                amount: Money("1", currency: .usd), category: .init(spaceID: space, id: leaf.id))
            return try LedgerEvent(
                id: event.id, metadata: event.metadata, dates: event.dates,
                content: .init(
                    components: event.components, movements: event.movements, classifications: [split]))
        }
        var selection = FinancialReportSelection()
        selection.categories = [.init(spaceID: space, id: categories[0].id)]
        let inherited = try calculate(base, events: events, categories: categories, selection: selection)
        #expect(inherited.report.rows.count == eventCount)
        #expect(inherited.elapsed < .seconds(30))

        selection.includeDescendants = false
        let exact = try calculate(base, events: events, categories: categories, selection: selection)
        #expect(exact.report.rows.isEmpty)
    }

    @Test func aCancelledTaskStopsTheCalculation() async throws {
        let base = try FinancialEngineFixture()
        let events = try (0..<200).map { _ in try base.expense("1") }
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events)
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day)))
        let basis = base.basis
        let task = Task {
            while !Task.isCancelled { await Task.yield() }
            return try FinancialReportEngine.calculate(read, currentReadBasis: basis)
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
