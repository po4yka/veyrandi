// swiftlint:disable:next unused_import
import Darwin  // clock_gettime_nsec_np; the analyzer does not see this C API use.
import Testing
import VeyrandiCore

/// Report validation and row selection stay linear in events, links, rows and categories at the documented limits.
/// The guard reads the CPU time of the calling thread, because machine load adds wall-clock time but almost no CPU
/// time. The calculations are synchronous, so one thread does all the work. The 30 s limit is above the linear cost
/// (9 s) and below the cost of rebuilding the category lookup for each row (43 s).
@Suite struct ReportScaleTests {
    private let eventCount = 20_000

    private func expectLinear(_ work: () throws -> Void) rethrows {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        try work()
        let used = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9
        #expect(used < 30, "CPU seconds: \(used)")
    }

    private func calculate(
        _ base: FinancialEngineFixture, events: [LedgerEvent], categories: [VeyrandiCore.Category] = [],
        selection: FinancialReportSelection, associations: FinancialReportAssociations = .init()
    ) throws -> FinancialReport {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events, catalog: .init(categories: categories))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day), selection: selection),
            associations: associations)
        return try #require(try FinancialReportEngine.calculate(read, currentReadBasis: base.basis).value)
    }

    @Test(.timeLimit(.minutes(15))) func selectingOneTagAmongManyTagLinksIsLinear() throws {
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
        try expectLinear {
            let result = try calculate(
                base, events: events, selection: selection, associations: .init(tags: tags, tagLinks: links))
            #expect(result.rows.count == eventCount / 2)
            #expect(result.totals.netSpending.value == (try ExactRational(ExactDecimal("10000"))))
        }
    }

    @Test(.timeLimit(.minutes(15))) func descendantMatchingOverADeepCategoryChainIsLinear() throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        var categories: [VeyrandiCore.Category] = [
            try VeyrandiCore.Category(
                metadata: base.metadata, name: "Root",
                color: .housing)
        ]
        for depth in 1..<2_000 {
            categories.append(
                try VeyrandiCore.Category(
                    metadata: base.metadata, name: "Level \(depth)",
                    parent: .init(spaceID: space, id: categories[depth - 1].id), color: .housing))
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
        var inheritedSelection = FinancialReportSelection()
        inheritedSelection.categories = [.init(spaceID: space, id: categories[0].id)]
        var exactSelection = inheritedSelection
        exactSelection.includeDescendants = false
        try expectLinear {
            let inherited = try calculate(base, events: events, categories: categories, selection: inheritedSelection)
            #expect(inherited.rows.count == eventCount)
            let exact = try calculate(base, events: events, categories: categories, selection: exactSelection)
            #expect(exact.rows.isEmpty)
        }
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
