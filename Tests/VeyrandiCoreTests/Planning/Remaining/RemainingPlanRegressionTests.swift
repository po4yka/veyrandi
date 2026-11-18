import Testing
import VeyrandiCore

struct RemainingPlanRegressionTests {
    @Test func refundableCashIsSeparateFromConsumption() throws {
        let fixture = try RemainingPlanFixture()
        let transport = try fixture.cost("Transport", price: "400")
        let service = try fixture.cost("Service", price: "250")
        let deposit = try fixture.cost("Deposit", price: "600", kind: .deposit)
        let result = try fixture.estimate([transport, service, deposit])
        #expect(result.value?.cash.target?.value == ExactRational(try ExactDecimal("1250")))
        #expect(result.value?.consumed.target?.value == ExactRational(try ExactDecimal("650")))
        #expect(result.value?.refundable.target?.value == ExactRational(try ExactDecimal("600")))
    }
    @Test func includedChildAndExplicitTaxDoNotDuplicate() throws {
        let fixture = try RemainingPlanFixture()
        let parent = try fixture.cost("Package", price: "100")
        let child = try CostComponent(
            metadata: fixture.finance.metadata, variant: parent.variant,
            definition: .init(
                name: "Included", kind: .item,
                parent: .init(spaceID: fixture.finance.metadata.spaceID, id: parent.id),
                pricing: .init(
                    unitPrice: Money("30", currency: .usd), estimate: EstimateRange(), includedInParent: true)))
        let tax = try fixture.cost("Tax", price: nil, kind: .tax)
        let taxBasis = try PlanTaxBasis(rate: ExactDecimal("0.2"), components: [parent.id])
        let result = try PlanCostEngine.evaluate(
            .init(
                plan: fixture.plan, variants: [fixture.variant],
                selected: [fixture.variant.id], components: [parent, child, tax], tax: [tax.id: taxBasis]),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.cash.target?.value == ExactRational(try ExactDecimal("120")))
        #expect(result.value?.additive.contains(child.id) == false)
    }
    @Test func exclusiveVariantsAndCyclesReject() throws {
        let fixture = try RemainingPlanFixture()
        let group = EntityID<PlanVariantGroup>()
        let first = try PlanVariant(
            metadata: fixture.finance.metadata, plan: fixture.variant.plan, name: "One", exclusiveGroup: group)
        let second = try PlanVariant(
            metadata: fixture.finance.metadata, plan: fixture.variant.plan, name: "Two", exclusiveGroup: group)
        #expect(throws: DomainValidationError.self) {
            try PlanCostEngine.evaluate(
                .init(plan: fixture.plan, variants: [first, second], selected: [first.id, second.id], components: []),
                context: fixture.context, current: fixture.finance.basis)
        }
    }
    @Test func requiredUnknownNeverClaimsZeroAndEmptyIsKnownZero() throws {
        let fixture = try RemainingPlanFixture()
        let unknown = try fixture.cost("Unknown", price: nil)
        let missing = try fixture.estimate([unknown])
        #expect(missing.value?.cash.target == nil)
        #expect(!missing.gaps.isEmpty)
        let empty = try fixture.estimate([])
        #expect(empty.value?.cash.target?.value == .zero)
        #expect(empty.coverage == .complete)
    }
    @Test func actualLinkCapsAreGlobalAcrossCostViews() throws {
        let fixture = try RemainingPlanFixture()
        let first = try fixture.cost("One", price: "100")
        let second = try fixture.cost("Two", price: "100")
        let event = try fixture.finance.expense("100")
        let part = try #require(event.components.first)
        let ledger = try LedgerBook(
            spaceID: fixture.finance.metadata.spaceID, accounts: [fixture.finance.account],
            units: [fixture.finance.unit], openings: [fixture.finance.opening], events: [event])
        var records = PlanActualRecords()
        records.costs = [first, second]
        records.links = try [first, second].map {
            try PlanActualLink(
                metadata: fixture.finance.metadata, cost: .init(spaceID: fixture.finance.metadata.spaceID, id: $0.id),
                actual: .init(spaceID: fixture.finance.metadata.spaceID, id: part.id),
                share: Money("60", currency: .usd))
        }
        let estimate = try fixture.estimate([first])
        // Links above the record amount pay nothing and each one is a gap (owner decision 1).
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.gaps.count == 2)
        #expect(result.value?.grossPaid.value == .zero)
    }
    @Test func fulfilmentIsSeparateFromFinancialSettlement() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Needed", price: "100")
        var records = PlanCompletionRecords()
        records.variants = [fixture.variant]
        records.selectedVariants = [fixture.variant.id]
        records.costs = [cost]
        let pending = try PlanCompletionEngine.evaluate(
            .init(plan: fixture.plan, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(pending.value?.canComplete == false)
        records.fulfilment.append(
            try ComponentFulfilment(
                metadata: fixture.finance.metadata,
                component: .init(spaceID: fixture.finance.metadata.spaceID, id: cost.id), status: .waived)
        )
        let waived = try PlanCompletionEngine.evaluate(
            .init(plan: fixture.plan, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(waived.value?.canComplete == true)
    }
}

extension RemainingPlanRegressionTests {
    @Test func includedRefundableChildReclassifiesWithoutAddingCash() throws {
        let fixture = try RemainingPlanFixture()
        let parent = try fixture.cost("Combined price", price: "100")
        let deposit = try CostComponent(
            metadata: fixture.finance.metadata, variant: parent.variant,
            definition: .init(
                name: "Included deposit", kind: .deposit,
                parent: .init(spaceID: fixture.finance.metadata.spaceID, id: parent.id),
                pricing: .init(
                    unitPrice: Money("30", currency: .usd), estimate: EstimateRange(), includedInParent: true)))
        let result = try fixture.estimate([parent, deposit])
        #expect(result.value?.cash.target?.value == ExactRational(try ExactDecimal("100")))
        #expect(result.value?.consumed.target?.value == ExactRational(try ExactDecimal("70")))
        #expect(result.value?.refundable.target?.value == ExactRational(try ExactDecimal("30")))
    }
}

extension RemainingPlanRegressionTests {
    @Test func dependentTaxBasesAreIndependentOfInputOrder() throws {
        let fixture = try RemainingPlanFixture()
        let item = try fixture.cost("Item", price: "100")
        let first = try fixture.cost("Tax", price: nil, kind: .tax)
        let second = try fixture.cost("Tax on tax", price: nil, kind: .tax)
        let rates = [
            first.id: try PlanTaxBasis(rate: ExactDecimal("0.1"), components: [item.id]),
            second.id: try PlanTaxBasis(rate: ExactDecimal("0.1"), components: [first.id]),
        ]
        let result = try PlanCostEngine.evaluate(
            .init(
                plan: fixture.plan, variants: [fixture.variant],
                selected: [fixture.variant.id], components: [item, second, first], tax: rates),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.cash.target?.value == ExactRational(try ExactDecimal("111")))
    }
}

extension RemainingPlanRegressionTests {
    @Test func cancellationRemovesIntentCashButRetainsHistoricalEstimate() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Cancelled purchase", price: "100")
        let cancelled = try PlannedSpending(
            id: fixture.plan.id, metadata: fixture.plan.metadata,
            definition: .init(name: "Cancelled", kind: .purchase, status: .cancelled))
        let estimate = try PlanCostEngine.evaluate(
            .init(
                plan: cancelled, variants: [fixture.variant],
                selected: [fixture.variant.id], components: [cost]), context: fixture.context,
            current: fixture.finance.basis)
        var records = PlanActualRecords()
        records.costs = [cost]
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: fixture.finance.book, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(estimate.value?.cash.target?.value == ExactRational(try ExactDecimal("100")))
        #expect(result.value?.unpaidCash?.value == .zero)
    }
}
