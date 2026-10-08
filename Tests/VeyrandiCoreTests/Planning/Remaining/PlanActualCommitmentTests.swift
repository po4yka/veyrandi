import Testing
import VeyrandiCore

struct PlanActualCommitmentTests {
    private func commitment(
        _ fixture: RemainingPlanFixture, owner: ObligationOwner, due: String
    ) throws -> PlanCommitment {
        let obligation = try Obligation(
            metadata: fixture.finance.metadata,
            terms: .init(
                direction: .payable, due: Money(due, currency: .usd), dueDate: fixture.finance.day, owner: owner))
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none, asOf: fixture.finance.day)
        return try PlanCommitment(obligation: obligation, item: item)
    }

    private func rootOwner(_ fixture: RemainingPlanFixture) -> ObligationOwner {
        .plan(.init(spaceID: fixture.finance.metadata.spaceID, id: fixture.plan.id))
    }

    private func evaluate(
        _ fixture: RemainingPlanFixture, estimate: FinancialCalculationResult<PlanCostCalculation>,
        costs: [CostComponent], commitments: [PlanCommitment]
    ) throws -> FinancialCalculationResult<PlanActualCalculation> {
        var records = PlanActualRecords()
        records.costs = costs
        records.commitments = commitments
        return try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: fixture.finance.book, records: records),
            context: fixture.context, current: fixture.finance.basis)
    }

    // F442: the obligation record is a captured read input.
    @Test func resultCapturesTheObligationRecordOfACommitment() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Need", price: "100")
        let item = try commitment(fixture, owner: rootOwner(fixture), due: "40")
        let result = try evaluate(
            fixture, estimate: fixture.estimate([cost]), costs: [cost], commitments: [item])
        let expected = try FinancialInputCapture.record(
            ScopedReference(spaceID: fixture.finance.metadata.spaceID, id: item.obligation.id),
            metadata: item.obligation.metadata)
        #expect(result.context.inputs.contains(expected))
    }

    @Test func commitmentRejectsACalendarItemOfAnotherObligation() throws {
        let fixture = try RemainingPlanFixture()
        let first = try commitment(fixture, owner: rootOwner(fixture), due: "40")
        let second = try commitment(fixture, owner: rootOwner(fixture), due: "50")
        #expect(throws: DomainValidationError.missingReference("commitment obligation")) {
            try PlanCommitment(obligation: first.obligation, item: second.item)
        }
    }

    // G-planning-plans-subs-16: the owner names the plan; there is no default to the root plan.
    @Test func commitmentWithoutPlanOwnerThrows() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Need", price: "100")
        let item = try commitment(fixture, owner: .independent, due: "40")
        #expect(throws: DomainValidationError.missingReference("commitment plan")) {
            try evaluate(fixture, estimate: fixture.estimate([cost]), costs: [cost], commitments: [item])
        }
    }

    @Test func commitmentOfAPlanOutsideTheEstimateThrows() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Need", price: "100")
        let stranger = ObligationOwner.plan(.init(spaceID: fixture.finance.metadata.spaceID, id: .init()))
        let item = try commitment(fixture, owner: stranger, due: "40")
        #expect(throws: DomainValidationError.missingReference("commitment plan")) {
            try evaluate(fixture, estimate: fixture.estimate([cost]), costs: [cost], commitments: [item])
        }
    }

    @Test func cancelledChildCommitmentSurvivesAndIsCountedOnce() throws {
        let fixture = try RemainingPlanFixture()
        let space = fixture.finance.metadata.spaceID
        let parentCost = try fixture.cost("Parent need", price: "50")
        let child = try PlannedSpending(
            metadata: fixture.finance.metadata,
            definition: .init(
                name: "Child", kind: .purchase, status: .cancelled, parent: .init(spaceID: space, id: fixture.plan.id)))
        let variant = try PlanVariant(
            metadata: fixture.finance.metadata, plan: .init(spaceID: space, id: child.id), name: "Child variant")
        let childCost = try CostComponent(
            metadata: fixture.finance.metadata, variant: .init(spaceID: space, id: variant.id),
            definition: .init(
                name: "Child historical", kind: .item,
                pricing: .init(unitPrice: Money("100", currency: .usd), estimate: EstimateRange())))
        var costInput = PlanCostInput(
            plan: fixture.plan, variants: [fixture.variant, variant], selected: [fixture.variant.id, variant.id],
            components: [parentCost, childCost])
        costInput.descendants = [child]
        let estimate = try PlanCostEngine.evaluate(costInput, context: fixture.context, current: fixture.finance.basis)
        let item = try commitment(fixture, owner: .plan(.init(spaceID: space, id: child.id)), due: "40")
        let result = try evaluate(fixture, estimate: estimate, costs: [parentCost, childCost], commitments: [item])
        // Cash need 50 for the active plan plus the surviving 40 of the cancelled child.
        #expect(result.value?.unpaidCash?.value == ExactRational(try ExactDecimal("90")))
        #expect(result.value?.survivingCommitments.value == ExactRational(try ExactDecimal("40")))
    }

    // F442: a trashed obligation has no financial effect, so its remaining amount is not a payable commitment.
    @Test func trashedObligationAddsNoPayableCommitment() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Need", price: "100")
        let active = try commitment(fixture, owner: rootOwner(fixture), due: "40")
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.finance.metadata.spaceID, createdAt: fixture.finance.metadata.createdAt,
            state: .trashed(removedAt: fixture.finance.metadata.createdAt))
        let trashed = try Obligation(id: active.obligation.id, metadata: removed, terms: active.obligation.terms)
        let item = try PlanCommitment(obligation: trashed, item: active.item)
        let result = try evaluate(fixture, estimate: fixture.estimate([cost]), costs: [cost], commitments: [item])
        #expect(result.value?.payableCommitments.value == .zero)
        #expect(result.value?.unpaidCash?.value == ExactRational(try ExactDecimal("100")))
    }

    // F449: a trashed plan has no estimate value; its payable commitments must not make evaluation throw.
    @Test func trashedPlanWithPayableCommitmentReturnsNoValue() throws {
        let fixture = try RemainingPlanFixture()
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.finance.metadata.spaceID, createdAt: fixture.finance.metadata.createdAt,
            state: .trashed(removedAt: fixture.finance.metadata.createdAt))
        let plan = try PlannedSpending(id: fixture.plan.id, metadata: removed, definition: fixture.plan.definition)
        let cost = try fixture.cost("Need", price: "100")
        let estimate = try PlanCostEngine.evaluate(
            .init(plan: plan, variants: [fixture.variant], selected: [fixture.variant.id], components: [cost]),
            context: fixture.context, current: fixture.finance.basis)
        let item = try commitment(fixture, owner: rootOwner(fixture), due: "40")
        let result = try evaluate(fixture, estimate: estimate, costs: [cost], commitments: [item])
        #expect(result.value == nil)
        #expect(result.gaps == ["inactive plan"])
    }
}
