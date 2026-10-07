import Testing
import VeyrandiCore

@Suite struct ContextReportTests {
    @Test func twoContextViewsDoNotDuplicateGlobalActuals() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try base.expense("100")
        let first = try Context(metadata: base.metadata, definition: .init(name: "Trip", kind: .trip))
        let second = try Context(metadata: base.metadata, definition: .init(name: "Event", kind: .event))
        let contexts = [first, second]
        let links = try contexts.map { context in
            try ContextLink(
                metadata: base.metadata, context: .init(spaceID: base.metadata.spaceID, id: context.id),
                target: .event(.init(spaceID: base.metadata.spaceID, id: event.id)))
        }
        let associations = FinancialReportAssociations(contexts: contexts, contextLinks: links)
        let source = try fixture.source([event])
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let global = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period), associations: associations),
            currentReadBasis: base.basis)
        var selected = FinancialReportSelection()
        selected.contexts = Set(links.map(\.context))
        let view = try FinancialReportEngine.calculate(
            .init(
                source: source, query: .init(period: period, selection: selected),
                associations: associations), currentReadBasis: base.basis)
        #expect(global.value?.totals.netSpending == view.value?.totals.netSpending)
        #expect(global.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("100"))))
    }
    @Test func contextApportionmentHasAnAggregateCap() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try base.expense("100")
        let context = try Context(metadata: base.metadata, definition: .init(name: "Trip", kind: .trip))
        let links = try (0..<2).map { _ in
            try ContextLink(
                metadata: base.metadata, context: .init(spaceID: base.metadata.spaceID, id: context.id),
                target: .event(.init(spaceID: base.metadata.spaceID, id: event.id)),
                attribution: .apportioned(Money("60", currency: .usd)))
        }
        var selection = FinancialReportSelection()
        selection.contexts = [.init(spaceID: base.metadata.spaceID, id: context.id)]
        let read = FinancialReportRead(
            source: try fixture.source([event]),
            query: .init(period: try .init(start: base.day, end: base.day), selection: selection),
            associations: .init(contexts: [context], contextLinks: links))
        #expect(throws: DomainValidationError.outOfRange("context shares")) {
            try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        }
    }

    @Test func splitAndContextFactorsScaleNativeCashOnce() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let original = try base.expense("100")
        let component = try #require(original.components.first)
        let category = try Category(metadata: base.metadata, name: "Selected category")
        let split = try ClassificationSplit(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
            amount: Money("40", currency: .usd), category: .init(spaceID: base.metadata.spaceID, id: category.id))
        let other = try ClassificationSplit(
            metadata: base.metadata, component: split.component, amount: Money("60", currency: .usd))
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements, classifications: [split, other]))
        let context = try Context(metadata: base.metadata, definition: .init(name: "Trip", kind: .trip))
        let link = try ContextLink(
            metadata: base.metadata, context: .init(spaceID: base.metadata.spaceID, id: context.id),
            target: .event(.init(spaceID: base.metadata.spaceID, id: event.id)),
            attribution: .apportioned(Money("50", currency: .usd)))
        let common = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(
            context: common,
            ledger: .init(
                spaceID: base.metadata.spaceID,
                accounts: [base.account], units: [base.unit], openings: [base.opening], events: [event],
                catalog: .init(categories: [category])))
        var selection = FinancialReportSelection()
        selection.contexts = [link.context]
        selection.categories = [.init(spaceID: base.metadata.spaceID, id: category.id)]
        let result = try FinancialReportEngine.calculate(
            .init(
                source: source, query: .init(period: .init(start: base.day, end: base.day), selection: selection),
                associations: .init(contexts: [context], contextLinks: [link])), currentReadBasis: base.basis)
        #expect(result.coverage == .complete)
        #expect(result.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("20"))))
        #expect(result.value?.totals.netCashFlow.value == (try ExactRational(ExactDecimal("-20"))))
        #expect(result.value?.rows.count == 1)
        let captured = Set(result.context.inputs.map(\.reference))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: category.id))))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: base.metadata.spaceID, id: split.id))))
    }
}
