import Foundation
import Testing
import VeyrandiCore

struct PlanActualLinkCostTests {
    private struct Setup {
        let fixture: RemainingPlanFixture
        let selected: CostComponent
        let event: LedgerEvent
        var space: SpaceID { fixture.finance.metadata.spaceID }

        init() throws {
            fixture = try RemainingPlanFixture()
            selected = try fixture.cost("Selected", price: "100")
            event = try fixture.finance.expense("60")
        }

        func link(_ cost: CostComponent, share: String) throws -> PlanActualLink {
            let part = try #require(event.components.first)
            return try PlanActualLink(
                metadata: fixture.finance.metadata, cost: .init(spaceID: space, id: cost.id),
                actual: .init(spaceID: space, id: part.id), share: Money(share, currency: .usd))
        }

        func evaluate(
            costs: [CostComponent], estimateOf: [CostComponent], variants: [PlanVariant], links: [PlanActualLink]
        ) throws -> FinancialCalculationResult<PlanActualCalculation> {
            let estimate = try PlanCostEngine.evaluate(
                .init(
                    plan: fixture.plan, variants: variants, selected: [fixture.variant.id], components: estimateOf),
                context: fixture.context, current: fixture.finance.basis)
            var records = PlanActualRecords()
            records.costs = costs
            records.links = links
            let ledger = try LedgerBook(
                spaceID: space, accounts: [fixture.finance.account], units: [fixture.finance.unit],
                openings: [fixture.finance.opening], events: [event])
            return try PlanActualEngine.evaluate(
                .init(estimate: estimate, ledger: ledger, records: records),
                context: fixture.context, current: fixture.finance.basis)
        }
    }

    // F424: an active claim on a trashed cost is a data error.
    @Test func activeLinkToTrashedCostThrowsInvalidState() throws {
        let setup = try Setup()
        let removed = try RecordMetadata.fixture(
            spaceID: setup.space, createdAt: setup.fixture.finance.metadata.createdAt,
            state: .trashed(removedAt: setup.fixture.finance.metadata.createdAt))
        let trashed = try CostComponent(
            id: .init(), metadata: removed, variant: .init(spaceID: setup.space, id: setup.fixture.variant.id),
            definition: .init(
                name: "Removed", kind: .item,
                pricing: .init(unitPrice: Money("10", currency: .usd), estimate: EstimateRange())))
        let link = try setup.link(trashed, share: "10")
        #expect {
            try setup.evaluate(
                costs: [setup.selected, trashed], estimateOf: [setup.selected, trashed],
                variants: [setup.fixture.variant], links: [link])
        } throws: { error in
            if case DomainValidationError.invalidState = error { return true }
            return false
        }
    }

    // F424: a payment on a cost outside the selected estimate is reported, not dropped silently.
    @Test func linkToUnselectedVariantCostAddsAGapNamingTheLink() throws {
        let setup = try Setup()
        let other = try PlanVariant(
            metadata: setup.fixture.finance.metadata, plan: .init(spaceID: setup.space, id: setup.fixture.plan.id),
            name: "Alternative")
        let unselected = try CostComponent(
            metadata: setup.fixture.finance.metadata, variant: .init(spaceID: setup.space, id: other.id),
            definition: .init(
                name: "Alternative cost", kind: .item,
                pricing: .init(unitPrice: Money("80", currency: .usd), estimate: EstimateRange())))
        let link = try setup.link(unselected, share: "30")
        let result = try setup.evaluate(
            costs: [setup.selected, unselected], estimateOf: [setup.selected, unselected],
            variants: [setup.fixture.variant, other], links: [link])
        #expect(result.gaps.count == 1)
        #expect(result.gaps.first?.contains(link.id.rawValue.uuidString) == true)
        #expect(result.value?.variance == nil)
        #expect(result.value?.unpaidCash == nil)
    }

    @Test func linkToSelectedCostAddsNoGap() throws {
        let setup = try Setup()
        let link = try setup.link(setup.selected, share: "30")
        let result = try setup.evaluate(
            costs: [setup.selected], estimateOf: [setup.selected], variants: [setup.fixture.variant], links: [link])
        #expect(result.gaps.isEmpty)
        #expect(result.value?.grossPaid.value == ExactRational(try ExactDecimal("30")))
    }
}
