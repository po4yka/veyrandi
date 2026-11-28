import Foundation
import Testing
import VeyrandiCore

struct ReviewedDebtSettlementReviewTests {
    private let fixture: DebtFixture

    init() throws { fixture = try DebtFixture() }

    private func basis() throws -> CalculationReadBasis {
        let space = fixture.metadata.spaceID
        return try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial))
    }

    private func waiver() throws -> DatedDebtSettlement {
        let settlement = try DebtSettlement(
            metadata: fixture.metadata, debt: fixture.reference, kind: .waiver,
            amounts: DebtSettlementAmounts(
                principal: Money("100", currency: .usd), interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd)))
        return try DatedDebtSettlement(settlement, date: fixture.day(1), reason: "Forgiven")
    }

    private func plan(_ settlements: [DatedDebtSettlement]) throws -> DebtPlan {
        try DebtPlan(
            debt: fixture.debt, opened: fixture.opened, settlements: settlements,
            policy: .init(accrual: .interestFree))
    }

    private func review(
        _ source: DebtPlan, change: DebtSettlementChange, zone: String = "UTC"
    ) throws -> ReviewedDebtSettlementChange {
        try ReviewedDebtSettlementChange(
            basis: basis(), source: source, change: change, reason: "Entered by mistake",
            cutoff: fixture.day(2), timeZoneIdentifier: zone)
    }

    @Test func unknownTimeZoneIsRejected() throws {
        let source = try plan([])
        #expect(throws: DomainValidationError.invalidValue("debt financial timezone")) {
            try review(source, change: .reversal(EntityID<DebtSettlement>()), zone: "Not/AZone")
        }
    }

    @Test func reversalNeedsAListedSettlement() throws {
        let source = try plan([])
        #expect(throws: DomainValidationError.debtSettlementUnavailable) {
            try review(source, change: .reversal(EntityID<DebtSettlement>()))
        }
        let listed = try waiver()
        let reviewed = try review(try plan([listed]), change: .reversal(listed.settlement.id))
        #expect(reviewed.change == .reversal(listed.settlement.id))
    }

    @Test func reviewHoldsOnlyOnTheCutoffDay() throws {
        let listed = try waiver()
        let reviewed = try review(try plan([listed]), change: .reversal(listed.settlement.id))
        let sameDay = Date(timeIntervalSince1970: 1_767_268_800 + 86_400 * 2)
        try reviewed.requireCurrentDay(at: sameDay)
        #expect(throws: DomainValidationError.invalidState("debt settlement review date changed")) {
            try reviewed.requireCurrentDay(at: sameDay.addingTimeInterval(86_400))
        }
    }
}
