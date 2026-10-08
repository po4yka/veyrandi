import Testing
import VeyrandiCore

struct PlanCompletionRulesTests {
    private let due = "100"

    /// A required cost with one payment stage whose obligation has the given calendar status.
    private struct Scenario {
        let fixture: RemainingPlanFixture
        let cost: CostComponent
        let stage: PaymentStage
        let commitment: PlanCommitment
        var space: SpaceID { fixture.finance.metadata.spaceID }

        init(
            status: ObligationCalendarStatus, cancelled: Bool = false, metadata: RecordMetadata? = nil
        ) throws {
            fixture = try RemainingPlanFixture()
            let finance = fixture.finance
            let space = finance.metadata.spaceID
            cost = try fixture.cost("Required", price: "100")
            let obligation = try Obligation(
                metadata: status == .inactive ? Self.trashed(finance.metadata) : finance.metadata,
                terms: .init(direction: .payable, due: Money("100", currency: .usd), dueDate: finance.day))
            let reference = ScopedReference<Obligation>(spaceID: space, id: obligation.id)
            let actual = ScopedReference<EventComponent>(spaceID: space, id: .init())
            func coverage(_ amount: String) throws -> [PaidCoverage] {
                let money = try Money(amount, currency: .usd)
                let part = try PaidCoverage(
                    metadata: finance.metadata, obligation: reference, actualComponent: actual,
                    amounts: .init(obligationMoney: money, actualMoney: money))
                return [part]
            }
            func money(_ amount: String) throws -> Money { try Money(amount, currency: .usd) }
            var covered: [PaidCoverage] = []
            var settlement = ObligationSettlement()
            switch status {
            case .unpaid, .inactive: break
            case .partial: covered = try coverage("40")
            case .paid: covered = try coverage("100")
            case .waived: settlement = try .init(waived: money("100"))
            case .cancelled: settlement = try .init(cancelled: money("100"))
            // Covered 60 and waived 40: nothing remains and nothing is cancelled.
            case .settled:
                covered = try coverage("60")
                settlement = cancelled ? try .init(cancelled: money("40")) : try .init(waived: money("40"))
            }
            let item = try ObligationCalendar.status(
                obligation: obligation, coverage: covered,
                actuals: CalendarActuals(available: [actual: money("100")], dates: [actual: finance.day]),
                settlement: settlement, asOf: finance.day)
            #expect(item.status == status)
            commitment = try PlanCommitment(obligation: obligation, item: item)
            stage = try PaymentStage(
                metadata: finance.metadata, component: .init(spaceID: space, id: cost.id), obligation: reference,
                dueDate: finance.day)
        }

        static func trashed(_ metadata: RecordMetadata) throws -> RecordMetadata {
            try RecordMetadata.fixture(
                spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: .trashed(removedAt: metadata.createdAt)
            )
        }

        func records() throws -> PlanCompletionRecords {
            var records = PlanCompletionRecords()
            records.variants = [fixture.variant]
            records.selectedVariants = [fixture.variant.id]
            records.costs = [cost]
            records.stages = [stage]
            records.obligations = [commitment]
            let fulfilled = try ComponentFulfilment(
                metadata: fixture.finance.metadata, component: .init(spaceID: space, id: cost.id), status: .fulfilled)
            records.fulfilment = [fulfilled]
            return records
        }

        func evaluate(
            _ records: PlanCompletionRecords, plan: PlannedSpending? = nil
        ) throws -> FinancialCalculationResult<PlanCompletionCalculation> {
            try PlanCompletionEngine.evaluate(
                .init(plan: plan ?? fixture.plan, records: records),
                context: fixture.context, current: fixture.finance.basis)
        }
    }

    // F831: a required stage completes only when it is paid, waived or settled without cancelled or remaining amounts.
    @Test(arguments: [
        ObligationCalendarStatus.unpaid, .partial, .paid, .waived, .cancelled, .settled, .inactive,
    ])
    func requiredStageCompletesOnlyWhenSettled(status: ObligationCalendarStatus) throws {
        let scenario = try Scenario(status: status)
        let result = try scenario.evaluate(scenario.records())
        let passes: Set<ObligationCalendarStatus> = [.paid, .waived, .settled]
        #expect(result.value?.canComplete == passes.contains(status))
        #expect(result.value?.unsettledStages == (passes.contains(status) ? [] : [scenario.stage.id]))
    }

    // F442: a trashed obligation cannot settle a stage, even when its stale calendar item reads as paid.
    @Test func trashedStageObligationDoesNotSettleItsStage() throws {
        let scenario = try Scenario(status: .paid)
        var records = try scenario.records()
        let paid = scenario.commitment
        let trashed = try Obligation(
            id: paid.obligation.id, metadata: Scenario.trashed(scenario.fixture.finance.metadata),
            terms: paid.obligation.terms)
        records.obligations = [try PlanCommitment(obligation: trashed, item: paid.item)]
        let result = try scenario.evaluate(records)
        #expect(result.value?.canComplete == false)
        #expect(result.value?.unsettledStages == [scenario.stage.id])
    }

    @Test func settledStageWithACancelledAmountBlocksCompletion() throws {
        let scenario = try Scenario(status: .settled, cancelled: true)
        let result = try scenario.evaluate(scenario.records())
        #expect(result.value?.canComplete == false)
        #expect(result.value?.unsettledStages == [scenario.stage.id])
    }

    // F460: the stage obligation is a captured read input and the decision sets are part of the result.
    @Test func resultCapturesTheStageObligationAndListsTheDecisionSets() throws {
        let scenario = try Scenario(status: .paid)
        var records = try scenario.records()
        let milestone = try Milestone(
            metadata: scenario.fixture.finance.metadata,
            plan: .init(spaceID: scenario.space, id: scenario.fixture.plan.id),
            name: "Inspection")
        records.milestones = [milestone]
        records.requiredMilestones = [milestone.id]
        records.optionalStages = [scenario.stage.id]
        let result = try scenario.evaluate(records)
        let obligation = scenario.commitment.obligation
        let expected = try FinancialInputCapture.record(
            ScopedReference(spaceID: scenario.space, id: obligation.id), metadata: obligation.metadata)
        #expect(result.context.inputs.contains(expected))
        #expect(result.value?.optionalStages == [scenario.stage.id])
        #expect(result.value?.requiredMilestones == [milestone.id])
    }

    @Test func requiredMilestoneBlocksUntilFulfilledOrWaived() throws {
        let scenario = try Scenario(status: .paid)
        for (status, blocks) in [
            (MilestoneStatus.pending, true), (.cancelled, true), (.fulfilled, false), (.waived, false),
        ] {
            var records = try scenario.records()
            let milestone = try Milestone(
                metadata: scenario.fixture.finance.metadata,
                plan: .init(spaceID: scenario.space, id: scenario.fixture.plan.id), name: "Inspection", status: status)
            records.milestones = [milestone]
            records.requiredMilestones = [milestone.id]
            let result = try scenario.evaluate(records)
            #expect(result.value?.canComplete == !blocks)
            #expect(result.value?.missingMilestones == (blocks ? [milestone.id] : []))
        }
    }

    // F441: a trashed required milestone has no financial effect and does not block.
    @Test func trashedRequiredMilestoneDoesNotBlockCompletion() throws {
        let scenario = try Scenario(status: .paid)
        var records = try scenario.records()
        let milestone = try Milestone(
            metadata: Scenario.trashed(scenario.fixture.finance.metadata),
            plan: .init(spaceID: scenario.space, id: scenario.fixture.plan.id), name: "Removed")
        records.milestones = [milestone]
        records.requiredMilestones = [milestone.id]
        let result = try scenario.evaluate(records)
        #expect(result.value?.canComplete == true)
        #expect(result.value?.missingMilestones == [])
    }

    @Test func cancelledPlanCannotComplete() throws {
        let scenario = try Scenario(status: .paid)
        let plan = try PlannedSpending(
            id: scenario.fixture.plan.id, metadata: scenario.fixture.finance.metadata,
            definition: .init(name: "Move", kind: .relocation, status: .cancelled))
        let result = try scenario.evaluate(scenario.records(), plan: plan)
        #expect(result.value?.cancelled == true)
        #expect(result.value?.canComplete == false)
    }

    @Test func trashedPlanReturnsNoValue() throws {
        let scenario = try Scenario(status: .paid)
        let plan = try PlannedSpending(
            id: scenario.fixture.plan.id, metadata: Scenario.trashed(scenario.fixture.finance.metadata),
            definition: scenario.fixture.plan.definition)
        let result = try scenario.evaluate(scenario.records(), plan: plan)
        #expect(result.value == nil)
        #expect(result.gaps == ["trashed plan"])
    }

    @Test func costsOfACancelledDescendantDoNotBlockCompletion() throws {
        let scenario = try Scenario(status: .paid)
        let space = scenario.space
        let child = try PlannedSpending(
            metadata: scenario.fixture.finance.metadata,
            definition: .init(
                name: "Child", kind: .purchase, status: .cancelled,
                parent: .init(spaceID: space, id: scenario.fixture.plan.id)))
        let variant = try PlanVariant(
            metadata: scenario.fixture.finance.metadata, plan: .init(spaceID: space, id: child.id),
            name: "Child variant")
        let childCost = try CostComponent(
            metadata: scenario.fixture.finance.metadata, variant: .init(spaceID: space, id: variant.id),
            definition: .init(
                name: "Child need", kind: .item,
                pricing: .init(unitPrice: Money("10", currency: .usd), estimate: EstimateRange())))
        var records = try scenario.records()
        records.descendants = [child]
        records.variants.append(variant)
        records.selectedVariants.insert(variant.id)
        records.costs.append(childCost)
        let result = try scenario.evaluate(records)
        #expect(result.value?.canComplete == true)
        #expect(result.value?.missingFulfilment == [])
    }

    // F425: only costs of selected variants with financial effect can block completion.
    @Test func costOfAnUnselectedVariantDoesNotBlockCompletion() throws {
        let scenario = try Scenario(status: .paid)
        let alternative = try PlanVariant(
            metadata: scenario.fixture.finance.metadata,
            plan: .init(spaceID: scenario.space, id: scenario.fixture.plan.id),
            name: "Alternative")
        let other = try CostComponent(
            metadata: scenario.fixture.finance.metadata, variant: .init(spaceID: scenario.space, id: alternative.id),
            definition: .init(
                name: "Alternative need", kind: .item,
                pricing: .init(unitPrice: Money("80", currency: .usd), estimate: EstimateRange())))
        var records = try scenario.records()
        records.variants.append(alternative)
        records.costs.append(other)
        let result = try scenario.evaluate(records)
        #expect(result.value?.canComplete == true)
        #expect(result.value?.missingFulfilment == [])
    }

    @Test func costOfATrashedSelectedVariantDoesNotBlockCompletion() throws {
        let scenario = try Scenario(status: .paid)
        let removed = try PlanVariant(
            metadata: Scenario.trashed(scenario.fixture.finance.metadata),
            plan: .init(spaceID: scenario.space, id: scenario.fixture.plan.id), name: "Removed")
        let other = try CostComponent(
            metadata: scenario.fixture.finance.metadata, variant: .init(spaceID: scenario.space, id: removed.id),
            definition: .init(
                name: "Removed need", kind: .item,
                pricing: .init(unitPrice: Money("80", currency: .usd), estimate: EstimateRange())))
        var records = try scenario.records()
        records.variants.append(removed)
        records.selectedVariants.insert(removed.id)
        records.costs.append(other)
        let result = try scenario.evaluate(records)
        #expect(result.value?.canComplete == true)
        #expect(result.value?.missingFulfilment == [])
    }

    @Test func requiredStageOfAnUnselectedVariantDoesNotBlockCompletion() throws {
        let scenario = try Scenario(status: .unpaid)
        var records = try scenario.records()
        records.selectedVariants = []
        let result = try scenario.evaluate(records)
        #expect(result.value?.unsettledStages == [])
        #expect(result.value?.missingFulfilment == [])
    }

    @Test func selectedVariantOutsideTheRecordsIsRejected() throws {
        let scenario = try Scenario(status: .paid)
        var records = try scenario.records()
        records.selectedVariants.insert(.init())
        #expect(throws: DomainValidationError.missingReference("completion requirement")) {
            try scenario.evaluate(records)
        }
    }
}
