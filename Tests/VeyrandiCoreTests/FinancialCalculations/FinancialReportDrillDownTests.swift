import Foundation
import Testing
import VeyrandiCore

/// A drill-down source says which part of a component a report used: the split, its original amount,
/// and the selected fraction (`selected amount = original * share`).
@Suite struct FinancialReportDrillDownTests {
    private let base: FinancialEngineFixture

    init() throws { base = try FinancialEngineFixture() }

    private var space: SpaceID { base.metadata.spaceID }

    private func decimal(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    private func report(
        ledger: LedgerBook, selection: FinancialReportSelection = .init(),
        associations: FinancialReportAssociations = .init()
    ) throws -> FinancialReport {
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: ledger),
                query: .init(period: .init(start: base.day, end: base.day), selection: selection),
                associations: associations),
            currentReadBasis: base.basis)
        return try #require(result.value)
    }

    @Test func aSelectedSplitIsOneSourceWithItsOwnAmount() throws {
        let original = try base.expense("100")
        let component = try #require(original.components.first)
        let ref = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let category = try Category(metadata: base.metadata, name: "Selected")
        let selected = try ClassificationSplit(
            metadata: base.metadata, component: ref, amount: Money("40", currency: .usd),
            category: .init(spaceID: space, id: category.id))
        let other = try ClassificationSplit(
            metadata: base.metadata, component: ref, amount: Money("60", currency: .usd))
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements, classifications: [selected, other]))
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account], units: [base.unit], openings: [base.opening],
            events: [event], catalog: .init(categories: [category]))
        var selection = FinancialReportSelection()
        selection.categories = [.init(spaceID: space, id: category.id)]
        let sources = try report(ledger: ledger, selection: selection).drillDown
        #expect(sources.count == 1)
        let source = try #require(sources.first)
        #expect(source.component == ref)
        #expect(source.split == .init(spaceID: space, id: selected.id))
        #expect(source.original == (try Money("40", currency: .usd)))
        #expect(source.share == .one)
    }

    @Test func aHalfLinkedContextSelectsHalfOfTheComponent() throws {
        let event = try base.expense("100")
        let context = try Context(metadata: base.metadata, definition: .init(name: "Trip", kind: .trip))
        let link = try ContextLink(
            metadata: base.metadata, context: .init(spaceID: space, id: context.id),
            target: .event(.init(spaceID: space, id: event.id)),
            attribution: .apportioned(Money("50", currency: .usd)))
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account], units: [base.unit], openings: [base.opening], events: [event])
        var selection = FinancialReportSelection()
        selection.contexts = [link.context]
        let sources = try report(
            ledger: ledger, selection: selection,
            associations: .init(contexts: [context], contextLinks: [link])
        ).drillDown
        let source = try #require(sources.first)
        #expect(sources.count == 1)
        #expect(source.split == nil)
        #expect(source.original == (try Money("100", currency: .usd)))
        #expect(source.share == (try decimal("0.5")))
    }

    @Test func aComponentOnTwoAccountsIsOneSourceWithTheSummedShare() throws {
        let second = try Account(metadata: base.metadata, name: "Second", type: .bank)
        let secondUnit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: space, id: second.id), currency: .usd)
        let money = try Money("100", currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: .expense, amount: money)
        let ref = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let first = try AccountMovement(
            metadata: base.metadata, component: ref, unit: base.unit, amount: Money("-60", currency: .usd))
        let rest = try AccountMovement(
            metadata: base.metadata, component: ref, unit: secondUnit, amount: Money("-40", currency: .usd))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(components: [component], movements: [first, rest]))
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account, second], units: [base.unit, secondUnit],
            openings: [base.opening], events: [event])
        let report = try report(ledger: ledger)
        let sources = try report.drillDown
        #expect(report.rows.count == 2)
        #expect(sources.count == 1)
        #expect(sources.first?.share == .one)
        #expect(sources.first?.original == money)
    }
}
