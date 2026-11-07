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

    // F841: the report applies a cap; the full-total rule belongs to ContextLink.validateFullyApportioned.
    @Test(arguments: [("30", "20", false), ("60", "40", true)])
    func partialSharesPassTheReportCapButNotTheFullTotalRule(
        _ first: String, _ second: String, _ fullyApportioned: Bool
    ) throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try base.expense("100")
        let target = ContextTarget.event(.init(spaceID: base.metadata.spaceID, id: event.id))
        let contexts = try ["Trip", "Event"].map {
            try Context(metadata: base.metadata, definition: .init(name: $0, kind: .other))
        }
        let links = try zip(contexts, [first, second]).map { context, amount in
            try ContextLink(
                metadata: base.metadata, context: .init(spaceID: base.metadata.spaceID, id: context.id),
                target: target, attribution: .apportioned(Money(amount, currency: .usd)))
        }
        let read = FinancialReportRead(
            source: try fixture.source([event]), query: .init(period: try .init(start: base.day, end: base.day)),
            associations: .init(contexts: contexts, contextLinks: links))
        let report = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        #expect(report.value != nil)
        let available = try Money("100", currency: .usd)
        if fullyApportioned {
            try ContextLink.validateFullyApportioned(links, available: available)
        } else {
            #expect(throws: DomainValidationError.invalidValue("context shares total")) {
                try ContextLink.validateFullyApportioned(links, available: available)
            }
        }
    }

    @Test func splitAndContextFactorsScaleNativeCashOnce() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let original = try base.expense("100")
        let component = try #require(original.components.first)
        let category = try Category(metadata: base.metadata, name: "Selected category", color: .housing)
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

    // MARK: Events with components in several currencies

    /// A 100 USD expense and a 10 EUR fee in one event, linked to one context. The reporting currency is
    /// USD and the fee has no rate, so its value stays unknown.
    private struct MixedCurrencyEvent {
        let scenario: FinancialReportFlowCompletenessTests.Scenario
        let event: LedgerEvent
        let context: Context

        init() throws {
            scenario = try .init()
            let base = scenario.base
            let space = base.metadata.spaceID
            let expense = try EventComponent(
                metadata: base.metadata, purpose: .expense, amount: Money("100", currency: .usd))
            let fee = try EventComponent(metadata: base.metadata, purpose: .fee, amount: Money("10", currency: .eur))
            let movements = [
                try AccountMovement(
                    metadata: base.metadata, component: .init(spaceID: space, id: expense.id), unit: base.unit,
                    amount: Money("-100", currency: .usd)),
                try AccountMovement(
                    metadata: base.metadata, component: .init(spaceID: space, id: fee.id), unit: scenario.eurUnit,
                    amount: Money("-10", currency: .eur)),
            ]
            event = try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day),
                content: .init(components: [expense, fee], movements: movements))
            context = try Context(metadata: base.metadata, definition: .init(name: "Trip", kind: .trip))
        }

        func report(_ attribution: ContextAttribution) throws -> FinancialReport {
            let base = scenario.base
            let space = base.metadata.spaceID
            let link = try ContextLink(
                metadata: base.metadata, context: .init(spaceID: space, id: context.id),
                target: .event(.init(spaceID: space, id: event.id)), attribution: attribution)
            let ledger = try LedgerBook(
                spaceID: space, accounts: [base.account, scenario.eurAccount], units: [base.unit, scenario.eurUnit],
                openings: [base.opening], events: [event])
            var selection = FinancialReportSelection()
            selection.contexts = [link.context]
            let result = try FinancialReportEngine.calculate(
                .init(
                    source: .init(
                        context: try .init(basis: base.basis, cutoff: base.day, reportingCurrency: .usd),
                        ledger: ledger),
                    query: .init(period: .init(start: base.day, end: base.day), selection: selection),
                    associations: .init(contexts: [context], contextLinks: [link])),
                currentReadBasis: base.basis)
            return try #require(result.value)
        }
    }

    private func share(_ report: FinancialReport, _ purpose: ComponentPurpose) throws -> ExactRational {
        try #require(report.rows.first { $0.purpose == purpose }).share
    }

    @Test func aShareInOneCurrencyApportionsOnlyTheComponentsInThatCurrency() throws {
        let report = try MixedCurrencyEvent().report(.apportioned(Money("30", currency: .usd)))
        #expect(try share(report, .expense) == (try ExactRational(ExactDecimal("0.3"))))
        #expect(report.rows.map(\.purpose) == [.expense])
        #expect(report.flowTotalsComplete)
        #expect(report.totals.expenses.value == (try ExactRational(ExactDecimal("30"))))
    }

    @Test func aShareAboveTheComponentsInItsCurrencyExceedsTheCap() throws {
        let mixed = try MixedCurrencyEvent()
        #expect(throws: DomainValidationError.outOfRange("context shares")) {
            try mixed.report(.apportioned(Money("120", currency: .usd)))
        }
    }

    @Test func aFullReferenceKeepsEveryComponentOfTheEvent() throws {
        let report = try MixedCurrencyEvent().report(.fullReference)
        #expect(report.rows.count == 2)
        #expect(try share(report, .expense) == .one)
        #expect(try share(report, .fee) == .one)
    }
}
