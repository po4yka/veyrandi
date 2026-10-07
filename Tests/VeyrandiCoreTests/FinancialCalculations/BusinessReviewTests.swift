import Testing
import VeyrandiCore

@Suite struct BusinessReviewTests {
    private func read(
        _ fixture: LifeReviewFixture, events: [LedgerEvent], extra: [(Account, AccountUnit)] = [],
        allocations: [(LedgerEvent, BusinessPurpose, Money)]
    ) throws -> BusinessCalculationRead {
        let items = try allocations.map { event, purpose, share in
            try BusinessAllocation(
                metadata: fixture.base.metadata,
                component: .init(spaceID: fixture.space, id: #require(event.components.first).id),
                definition: .init(purpose: purpose, share: share))
        }
        return BusinessCalculationRead(
            source: try fixture.source(events, extra: extra),
            period: try .init(start: fixture.base.day, end: fixture.base.day),
            allocations: items)
    }

    // G-life-1
    @Test(arguments: [("40", true), ("41", false)])
    func reimbursementOfABalancedPrincipalUsesItsLinkedSide(_ share: String, _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let (positionAccount, position) = try fixture.positionUnit()
        let receipt = try fixture.balancedReceipt(position: "40", cash: "40", positionUnit: position)
        let read = try read(
            fixture, events: [receipt], extra: [(positionAccount, position)],
            allocations: [(receipt, .reimbursement, Money(share, currency: .usd))])
        if valid {
            let result = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
            #expect(result.value?.reimbursements.value == (try ExactRational(ExactDecimal("40"))))
        } else {
            #expect(throws: DomainValidationError.outOfRange("business actual shares")) {
                try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
            }
        }
    }

    @Test func reimbursementOfAnUnbalancedMixedPrincipalIsRejected() throws {
        let fixture = try LifeReviewFixture()
        let (positionAccount, position) = try fixture.positionUnit()
        let receipt = try fixture.balancedReceipt(
            position: "40", cash: "30", component: "10", positionUnit: position)
        let read = try read(
            fixture, events: [receipt], extra: [(positionAccount, position)],
            allocations: [(receipt, .reimbursement, Money("10", currency: .usd))])
        #expect(throws: DomainValidationError.invalidValue("unbalanced debt settlement")) {
            try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        }
    }

    // G-life-4
    @Test(arguments: ["no rate", "rate after the event"])
    func missingAcceptedRateIsNotACurrencyMismatch(_ case: String) throws {
        let fixture = try LifeReviewFixture()
        let (euroAccount, euro) = try fixture.eurUnit()
        let later = try FinancialDate(year: 2026, month: 10, day: 2)
        let rates = try `case` == "no rate" ? [] : [fixture.eurRate("1.25", on: later)]
        let income = try fixture.eurEvent(.income, "100", unit: euro, rates: rates)
        let read = try read(
            fixture, events: [income], extra: [(euroAccount, euro)],
            allocations: [(income, .income, Money("10", currency: .usd))])
        #expect(throws: DomainValidationError.missingReference("accepted conversion basis")) {
            try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        }
    }

    // F482
    @Test(arguments: [(["40.09"], true), (["40.10"], false), (["20.05", "20.04"], true)])
    func foreignShareIsQuantizedToTheComponentMinorUnits(_ shares: [String], _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let (euroAccount, euro) = try fixture.eurUnit()
        let rate = try fixture.eurRate("1.25", on: fixture.base.day)
        let income = try fixture.eurEvent(.income, "32.07", unit: euro, rates: [rate])
        let read = try read(
            fixture, events: [income], extra: [(euroAccount, euro)],
            allocations: shares.map { (income, .income, try Money($0, currency: .usd)) })
        if valid {
            _ = try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
        } else {
            #expect(throws: DomainValidationError.outOfRange("business actual shares")) {
                try LifeCalculationEngine.business(read, currentReadBasis: fixture.base.basis)
            }
        }
    }
}
