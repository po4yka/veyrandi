import Foundation
import Testing
import VeyrandiCore

struct PlanActualDepositBasisTests {
    @Test func exposurePaidByANonDepositActualIsRejected() throws {
        let fixture = try RemainingDepositFixture()
        let cost = try fixture.plan.cost("Deposit", price: "100", kind: .deposit)
        let paid = try fixture.event("100", purpose: .expense)
        let link = try fixture.link(cost, actual: #require(paid.components.first), share: "100")
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [link]
        records.exposures = [try fixture.exposure(link)]
        #expect(throws: DomainValidationError.invalidValue("deposit actual basis")) {
            try PlanActualEngine.evaluate(
                .init(estimate: fixture.plan.estimate([cost]), ledger: fixture.ledger([paid]), records: records),
                context: fixture.plan.context, current: fixture.plan.finance.basis)
        }
    }

    @Test func settlementInAForeignCurrencyNeedsItsLedgerEvent() throws {
        let fixture = try RemainingDepositFixture()
        let finance = fixture.plan.finance
        let space = finance.metadata.spaceID
        let cost = try fixture.plan.cost("Deposit", price: "100", kind: .deposit)
        let paid = try fixture.event("100", purpose: .depositExposure)
        let link = try fixture.link(cost, actual: #require(paid.components.first), share: "100")
        let exposure = try fixture.exposure(link, returned: "40")
        let settlement = try PlanDepositSettlement(
            metadata: finance.metadata,
            basis: .init(
                exposure: .init(spaceID: space, id: exposure.id),
                actual: .init(spaceID: space, id: EntityID<EventComponent>()),
                share: Money("40", currency: .eur), kind: .returned))
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [link]
        records.exposures = [exposure]
        records.depositSettlements = [settlement]
        #expect(throws: DomainValidationError.missingReference("deposit settlement event")) {
            try PlanActualEngine.evaluate(
                .init(estimate: fixture.plan.estimate([cost]), ledger: fixture.ledger([paid]), records: records),
                context: fixture.plan.context, current: finance.basis)
        }
    }

    @Test func settlementBeforeTheFinancialPaymentAddsOneGap() throws {
        let fixture = try RemainingDepositFixture()
        let finance = fixture.plan.finance
        let cost = try fixture.plan.cost("Deposit", price: "100", kind: .deposit)
        let paid = try fixture.event("100", purpose: .depositExposure, day: finance.day.adding(days: 5))
        let returned = try fixture.event("40", purpose: .depositReturn)
        let paidLink = try fixture.link(cost, actual: #require(paid.components.first), share: "100")
        let returnLink = try fixture.link(cost, actual: #require(returned.components.first), share: "40")
        let exposure = try fixture.exposure(paidLink, returned: "40")
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [paidLink, returnLink]
        records.exposures = [exposure]
        records.depositSettlements = [
            try fixture.settlement(exposure, actual: #require(returned.components.first), share: "40")
        ]
        let result = try PlanActualEngine.evaluate(
            .init(estimate: fixture.plan.estimate([cost]), ledger: fixture.ledger([paid, returned]), records: records),
            context: fixture.plan.context, current: finance.basis)
        #expect(result.gaps.filter { $0 == "deposit settlement before financial payment" }.count == 1)
    }
}
