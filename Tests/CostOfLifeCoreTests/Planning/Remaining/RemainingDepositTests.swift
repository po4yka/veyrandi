import CostOfLifeCore
import Testing

struct RemainingDepositTests {
    @Test func partialDepositAllocationRetainsOnlyItsExposure() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Deposit share", price: "150", kind: .deposit)
        let part = try EventComponent(
            metadata: fixture.finance.metadata, purpose: .depositExposure,
            amount: Money("600", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.finance.metadata,
            component: .init(spaceID: fixture.finance.metadata.spaceID, id: part.id), unit: fixture.finance.unit,
            amount: part.amount.negated())
        let event = try LedgerEvent(
            metadata: fixture.finance.metadata, dates: .init(financialDate: fixture.finance.day),
            content: .init(components: [part], movements: [movement]))
        let ledger = try LedgerBook(
            spaceID: fixture.finance.metadata.spaceID, accounts: [fixture.finance.account],
            units: [fixture.finance.unit], openings: [fixture.finance.opening], events: [event])
        let costRef = ScopedReference<CostComponent>(spaceID: fixture.finance.metadata.spaceID, id: cost.id)
        let actualRef = ScopedReference<EventComponent>(spaceID: fixture.finance.metadata.spaceID, id: part.id)
        var records = PlanActualRecords()
        records.costs = [cost]
        let link = try PlanActualLink(
            metadata: fixture.finance.metadata, cost: costRef, actual: actualRef,
            share: Money("150", currency: .usd))
        records.links = [link]
        let amounts = try DepositExposureAmounts(
            paid: link.share, returned: Money("0", currency: .usd),
            retained: Money("0", currency: .usd), disputed: Money("40", currency: .usd))
        records.exposures = [
            try DepositExposure(metadata: fixture.finance.metadata, cost: costRef, payment: actualRef, amounts: amounts)
        ]
        let estimate = try fixture.estimate([cost])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.grossPaid.value == ExactRational(try ExactDecimal("150")))
        #expect(result.value?.refundableExposure.value == ExactRational(try ExactDecimal("150")))
        #expect(result.value?.disputed.value == ExactRational(try ExactDecimal("40")))
        #expect(result.value?.consumed.value == .zero)
    }
}

extension RemainingDepositTests {
    @Test func futureDepositReturnDoesNotReduceCurrentExposure() throws {
        let fixture = try RemainingDepositFixture()
        let cost = try fixture.plan.cost("Deposit", price: "600", kind: .deposit)
        let paid = try fixture.event("600", purpose: .depositExposure)
        let returned = try fixture.event("200", purpose: .depositReturn, day: fixture.plan.finance.day.adding(days: 1))
        let payment = try #require(paid.components.first)
        let refund = try #require(returned.components.first)
        let paidLink = try fixture.link(cost, actual: payment, share: "600")
        let refundLink = try fixture.link(cost, actual: refund, share: "200")
        let exposure = try fixture.exposure(paidLink, returned: "200", disputed: "100")
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [paidLink, refundLink]
        records.exposures = [exposure]
        records.depositSettlements = [try fixture.settlement(exposure, actual: refund, share: "200")]
        let estimate = try fixture.plan.estimate([cost])
        let ledger = try fixture.ledger([paid, returned])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.plan.context, current: fixture.plan.finance.basis)
        #expect(result.value?.refundableExposure.value == ExactRational(try ExactDecimal("600")))
        #expect(result.value?.refunded.value == .zero)
        #expect(result.value?.disputed.value == ExactRational(try ExactDecimal("100")))
    }
    @Test func multiplePaymentsAndOneReturnAreAllocatedOnce() throws {
        let fixture = try RemainingDepositFixture()
        let cost = try fixture.plan.cost("Deposit", price: "300", kind: .deposit)
        let firstEvent = try fixture.event("100", purpose: .depositExposure)
        let secondEvent = try fixture.event("200", purpose: .depositExposure)
        let returnEvent = try fixture.event("150", purpose: .depositReturn)
        let first = try #require(firstEvent.components.first)
        let second = try #require(secondEvent.components.first)
        let returned = try #require(returnEvent.components.first)
        let firstLink = try fixture.link(cost, actual: first, share: "100")
        let secondLink = try fixture.link(cost, actual: second, share: "200")
        let returnLink = try fixture.link(cost, actual: returned, share: "150")
        let firstExposure = try fixture.exposure(firstLink, returned: "50", disputed: "20")
        let secondExposure = try fixture.exposure(secondLink, returned: "100", disputed: "10")
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [firstLink, secondLink, returnLink]
        records.exposures = [firstExposure, secondExposure]
        records.depositSettlements = try [
            fixture.settlement(firstExposure, actual: returned, share: "50"),
            fixture.settlement(secondExposure, actual: returned, share: "100"),
        ]
        let estimate = try fixture.plan.estimate([cost])
        let ledger = try fixture.ledger([firstEvent, secondEvent, returnEvent])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.plan.context, current: fixture.plan.finance.basis)
        #expect(result.value?.netCashPaid.value == ExactRational(try ExactDecimal("150")))
        #expect(result.value?.refundableExposure.value == ExactRational(try ExactDecimal("150")))
        #expect(result.value?.disputed.value == ExactRational(try ExactDecimal("30")))
        #expect(result.value?.consumed.value == .zero)
    }
}
