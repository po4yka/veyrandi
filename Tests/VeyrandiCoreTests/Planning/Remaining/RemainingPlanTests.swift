import Foundation
import Testing
import VeyrandiCore

struct RemainingPlanTests {
    @Test func quantityAndSeparateDelivery() throws {
        let fixture = try RemainingPlanFixture()
        let item = try fixture.cost("Two items", price: "100", quantity: "2")
        let delivery = try fixture.cost("Delivery", price: "20", kind: .delivery)
        let result = try fixture.estimate([item, delivery])
        #expect(result.value?.cash.target?.value == ExactRational(try ExactDecimal("220")))
        #expect(result.coverage == .complete)
    }
}

extension RemainingPlanTests {
    @Test func depositRetentionNeedsActualEvidence() throws {
        let fixture = try RemainingPlanFixture()
        let deposit = try fixture.cost("Deposit", price: "600", kind: .deposit)
        let estimate = try fixture.estimate([deposit])
        let actual = try EventComponent(
            metadata: fixture.finance.metadata, purpose: .depositExposure,
            amount: Money("600", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.finance.metadata,
            component: .init(spaceID: fixture.finance.metadata.spaceID, id: actual.id), unit: fixture.finance.unit,
            amount: Money("-600", currency: .usd))
        let event = try LedgerEvent(
            metadata: fixture.finance.metadata,
            dates: .init(financialDate: fixture.finance.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [actual], movements: [movement]))
        let ledger = try LedgerBook(
            spaceID: fixture.finance.metadata.spaceID, accounts: [fixture.finance.account],
            units: [fixture.finance.unit], openings: [fixture.finance.opening], events: [event])
        let costReference = ScopedReference<CostComponent>(spaceID: fixture.finance.metadata.spaceID, id: deposit.id)
        let actualReference = ScopedReference<EventComponent>(spaceID: fixture.finance.metadata.spaceID, id: actual.id)
        let link = try PlanActualLink(
            metadata: fixture.finance.metadata, cost: costReference,
            actual: actualReference, share: actual.amount)
        let exposure = try DepositExposure(
            metadata: fixture.finance.metadata, cost: costReference, payment: actualReference,
            amounts: .init(
                paid: actual.amount, returned: Money("0", currency: .usd),
                retained: Money("100", currency: .usd), disputed: Money("0", currency: .usd)))
        var records = PlanActualRecords()
        records.costs = [deposit]
        records.links = [link]
        records.exposures = [exposure]
        let input = PlanActualInput(estimate: estimate, ledger: ledger, records: records)
        #expect(throws: DomainValidationError.self) {
            try PlanActualEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
        }
    }
}
