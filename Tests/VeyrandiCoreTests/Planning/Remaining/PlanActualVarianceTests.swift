import Testing
import VeyrandiCore

/// Planning engine review F448: the sign of the plan variance, consumed cost minus the selected target.
struct PlanActualVarianceTests {
    private func variance(estimate: String, paid: String) throws -> ExactRational? {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Need", price: estimate)
        let space = fixture.finance.metadata.spaceID
        let payment = try fixture.finance.expense(paid)
        let part = try #require(payment.components.first)
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links.append(
            try PlanActualLink(
                metadata: fixture.finance.metadata, cost: .init(spaceID: space, id: cost.id),
                actual: .init(spaceID: space, id: part.id), share: Money(paid, currency: .usd)))
        let ledger = try LedgerBook(
            spaceID: space, accounts: [fixture.finance.account], units: [fixture.finance.unit],
            openings: [fixture.finance.opening], events: [payment])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: try fixture.estimate([cost]), ledger: ledger, records: records),
            context: fixture.context, current: fixture.finance.basis)
        return result.value?.variance?.value
    }

    @Test func spendingAboveTheTargetGivesAPositiveVariance() throws {
        #expect(try variance(estimate: "100", paid: "120") == ExactRational(try ExactDecimal("20")))
    }

    @Test func spendingBelowTheTargetGivesANegativeVariance() throws {
        #expect(try variance(estimate: "500", paid: "480") == ExactRational(try ExactDecimal("-20")))
    }

    @Test func spendingTheTargetGivesZeroVariance() throws {
        #expect(try variance(estimate: "100", paid: "100") == .zero)
    }
}
