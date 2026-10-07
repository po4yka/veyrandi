import Testing
import VeyrandiCore

struct PlanActualPurposeTests {
    private func gap(_ result: FinancialCalculationResult<PlanActualCalculation>, prefix: String) -> Bool {
        result.gaps.contains { $0.hasPrefix(prefix) }
    }

    // F446: a deposit purpose belongs to a deposit cost, and an exposure belongs to an active deposit cost.
    @Test func depositExposureActualLinkedToAnItemCostIsRejected() throws {
        let fixture = try RemainingDepositFixture()
        let item = try fixture.plan.cost("Item", price: "100")
        let paid = try fixture.event("100", purpose: .depositExposure)
        let link = try fixture.link(item, actual: try #require(paid.components.first), share: "100")
        var records = PlanActualRecords()
        records.costs = [item]
        records.links = [link]
        #expect(throws: DomainValidationError.invalidValue("plan actual purpose")) {
            try PlanActualEngine.evaluate(
                .init(
                    estimate: try fixture.plan.estimate([item]), ledger: try fixture.ledger([paid]), records: records),
                context: fixture.plan.context, current: fixture.plan.finance.basis)
        }
    }

    @Test func depositExposureOnAnItemCostIsRejected() throws {
        let fixture = try RemainingDepositFixture()
        let item = try fixture.plan.cost("Item", price: "100")
        let paid = try fixture.event("100", purpose: .depositExposure)
        let payment = try #require(paid.components.first)
        let space = fixture.plan.finance.metadata.spaceID
        let exposure = try DepositExposure(
            metadata: fixture.plan.finance.metadata, cost: .init(spaceID: space, id: item.id),
            payment: .init(spaceID: space, id: payment.id),
            amounts: .init(
                paid: Money("0", currency: .usd), returned: Money("0", currency: .usd),
                retained: Money("0", currency: .usd), disputed: Money("0", currency: .usd)))
        var records = PlanActualRecords()
        records.costs = [item]
        records.exposures = [exposure]
        #expect(throws: DomainValidationError.invalidValue("deposit exposure cost")) {
            try PlanActualEngine.evaluate(
                .init(
                    estimate: try fixture.plan.estimate([item]), ledger: try fixture.ledger([paid]), records: records),
                context: fixture.plan.context, current: fixture.plan.finance.basis)
        }
    }

    // F435: a retained deposit link needs an active exposure on its cost.
    @Test func retainedDepositLinkWithoutExposureAddsAGap() throws {
        let fixture = try RemainingDepositFixture()
        let cost = try fixture.plan.cost("Deposit", price: "100", kind: .deposit)
        let retained = try fixture.event("40", purpose: .retainedDeposit)
        let link = try fixture.link(cost, actual: try #require(retained.components.first), share: "40")
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [link]
        let result = try PlanActualEngine.evaluate(
            .init(
                estimate: try fixture.plan.estimate([cost]), ledger: try fixture.ledger([retained]), records: records),
            context: fixture.plan.context, current: fixture.plan.finance.basis)
        #expect(gap(result, prefix: "deposit exposure missing"))
        #expect(result.value?.variance == nil)
    }

    // F452: a refund beyond the payments of its cost is reported.
    private func refundResult(refund: String, payment: String?) throws -> FinancialCalculationResult<
        PlanActualCalculation
    > {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Need", price: "100")
        let space = fixture.finance.metadata.spaceID
        var events: [LedgerEvent] = []
        var records = PlanActualRecords()
        records.costs = [cost]
        func link(_ event: LedgerEvent, _ share: String) throws -> PlanActualLink {
            try PlanActualLink(
                metadata: fixture.finance.metadata, cost: .init(spaceID: space, id: cost.id),
                actual: .init(spaceID: space, id: try #require(event.components.first).id),
                share: Money(share, currency: .usd))
        }
        if let payment {
            let paid = try fixture.finance.expense(payment)
            events.append(paid)
            records.links.append(try link(paid, payment))
        }
        let refundPart = try EventComponent(
            metadata: fixture.finance.metadata, purpose: .refund, amount: Money(refund, currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.finance.metadata, component: .init(spaceID: space, id: refundPart.id),
            unit: fixture.finance.unit, amount: refundPart.amount)
        let refunded = try LedgerEvent(
            metadata: fixture.finance.metadata, dates: .init(financialDate: fixture.finance.day),
            content: .init(components: [refundPart], movements: [movement]))
        events.append(refunded)
        records.links.append(try link(refunded, refund))
        let ledger = try LedgerBook(
            spaceID: space, accounts: [fixture.finance.account], units: [fixture.finance.unit],
            openings: [fixture.finance.opening], events: events)
        return try PlanActualEngine.evaluate(
            .init(estimate: try fixture.estimate([cost]), ledger: ledger, records: records),
            context: fixture.context, current: fixture.finance.basis)
    }

    @Test func refundWithoutPaymentAddsAGapAndHidesVariance() throws {
        let result = try refundResult(refund: "20", payment: nil)
        #expect(gap(result, prefix: "plan refund exceeds paid"))
        #expect(result.value?.variance == nil)
        #expect(result.value?.unpaidCash == nil)
    }

    @Test func refundBeyondThePaymentAddsAGap() throws {
        let result = try refundResult(refund: "50", payment: "40")
        #expect(gap(result, prefix: "plan refund exceeds paid"))
    }

    @Test func refundWithinThePaymentAddsNoGap() throws {
        let result = try refundResult(refund: "20", payment: "60")
        #expect(result.gaps.isEmpty)
        #expect(result.value?.consumed.value == ExactRational(try ExactDecimal("40")))
        #expect(result.value?.variance != nil)
    }

    // G-planning-plans-subs-17: payable commitments are the total, surviving commitments are the cancelled subtotal.
    @Test func payableCommitmentsAreTheTotalAndSurvivingAreTheCancelledSubtotal() throws {
        let fixture = try RemainingPlanFixture()
        let space = fixture.finance.metadata.spaceID
        let parentCost = try fixture.cost("Parent need", price: "50")
        let child = try PlannedSpending(
            metadata: fixture.finance.metadata,
            definition: .init(
                name: "Child", kind: .purchase, status: .cancelled, parent: .init(spaceID: space, id: fixture.plan.id)))
        var input = PlanCostInput(
            plan: fixture.plan, variants: [fixture.variant], selected: [fixture.variant.id], components: [parentCost])
        input.descendants = [child]
        let estimate = try PlanCostEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
        func commitment(owner: EntityID<PlannedSpending>, due: String) throws -> PlanCommitment {
            let obligation = try Obligation(
                metadata: fixture.finance.metadata,
                terms: .init(
                    direction: .payable, due: Money(due, currency: .usd), dueDate: fixture.finance.day,
                    owner: .plan(.init(spaceID: space, id: owner))))
            return try PlanCommitment(
                obligation: obligation,
                item: ObligationCalendar.status(
                    obligation: obligation, coverage: [], availableActual: [:], asOf: fixture.finance.day))
        }
        var records = PlanActualRecords()
        records.costs = [parentCost]
        records.commitments = [
            try commitment(owner: fixture.plan.id, due: "100"), try commitment(owner: child.id, due: "40"),
        ]
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: fixture.finance.book, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.payableCommitments.value == ExactRational(try ExactDecimal("140")))
        #expect(result.value?.survivingCommitments.value == ExactRational(try ExactDecimal("40")))
    }
}
