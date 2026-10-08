import Testing
import VeyrandiCore

/// F50: a deposit leaves cash once, with its exposure. A return brings cash back. A retention moves no cash and
/// turns the retained part of the exposure into consumed cost.
struct DepositRetentionTests {
    private func quantity(_ value: String) throws -> ExactRational { try ExactRational(ExactDecimal(value)) }

    @Test func exposureThenPartialReturnThenRetentionCountsTheCashOnce() throws {
        let fixture = try RemainingDepositFixture()
        let finance = fixture.plan.finance
        let cost = try fixture.plan.cost("Deposit", price: "500", kind: .deposit)
        let paid = try fixture.event("500", purpose: .depositExposure)
        let returned = try fixture.event("300", purpose: .depositReturn)
        let retained = try fixture.event("200", purpose: .retainedDeposit)
        let paidLink = try fixture.link(cost, actual: try #require(paid.components.first), share: "500")
        let returnLink = try fixture.link(cost, actual: try #require(returned.components.first), share: "300")
        let retainLink = try fixture.link(cost, actual: try #require(retained.components.first), share: "200")
        let exposure = try DepositExposure(
            metadata: finance.metadata, cost: paidLink.cost, payment: paidLink.actual,
            amounts: .init(
                paid: paidLink.share, returned: Money("300", currency: .usd), retained: Money("200", currency: .usd),
                disputed: Money("0", currency: .usd)))
        let space = finance.metadata.spaceID
        func settlement(_ link: PlanActualLink, _ kind: PlanDepositSettlementKind) throws -> PlanDepositSettlement {
            try PlanDepositSettlement(
                metadata: finance.metadata,
                basis: .init(
                    exposure: .init(spaceID: space, id: exposure.id), actual: link.actual, share: link.share,
                    kind: kind))
        }
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [paidLink, returnLink, retainLink]
        records.exposures = [exposure]
        records.depositSettlements = [
            try settlement(returnLink, .returned), try settlement(retainLink, .retained),
        ]
        let ledger = try fixture.ledger([paid, returned, retained])

        let result = try PlanActualEngine.evaluate(
            .init(estimate: try fixture.plan.estimate([cost]), ledger: ledger, records: records),
            context: fixture.plan.context, current: finance.basis)

        #expect(result.gaps.isEmpty)
        let actual = try #require(result.value)
        #expect(actual.grossPaid.value == (try quantity("500")))
        #expect(actual.refunded.value == (try quantity("300")))
        #expect(actual.netCashPaid.value == (try quantity("200")))
        #expect(actual.consumed.value == (try quantity("200")))
        #expect(actual.refundableExposure.value == .zero)
        // The ledger agrees: the opening 1000 fell by the 200 that stayed with the payee, not by 700.
        let balance = try ledger.balance(for: finance.reference, asOf: finance.day)
        #expect(balance.basis == .anchored(try Money("800", currency: .usd)))
    }
}
