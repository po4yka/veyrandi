import Foundation
import Testing
import VeyrandiCore

struct PlanActualDepositEvidenceTests {
    // F454: only a current settlement of a selected cost may add a conversion gap, and only once.
    @Test func futureForeignSettlementWithoutEvidenceKeepsVarianceAvailable() throws {
        let scenario = try ForeignDepositFixture(returnDayOffset: 1, eurPerUSD: nil)
        let result = try scenario.evaluate(declaredReturned: "50")
        #expect(result.gaps.isEmpty)
        #expect(result.value?.variance != nil)
        #expect(result.value?.unpaidCash != nil)
    }

    @Test func currentForeignSettlementWithoutEvidenceAddsOneGap() throws {
        let scenario = try ForeignDepositFixture(returnDayOffset: 0, eurPerUSD: nil)
        let result = try scenario.evaluate(declaredReturned: "50")
        #expect(result.gaps.count == 1)
        #expect(result.gaps.first?.hasPrefix("deposit settlement FX") == true)
        #expect(result.value?.variance == nil)
        #expect(result.value?.unpaidCash == nil)
    }

    // F422: 100 EUR at 3 EUR per USD is 33.333... USD, which quantizes once to 33.33 USD (half even).
    @Test func nonTerminatingInverseConversionMatchesTheQuantizedDeclaredAmount() throws {
        let scenario = try ForeignDepositFixture(eurPerUSD: "3")
        let result = try scenario.evaluate(declaredReturned: "33.33")
        #expect(result.value?.refundableExposure.value == ExactRational(try ExactDecimal("66.67")))
    }

    @Test func declaredAmountAboveTheQuantizedConversionIsRejected() throws {
        let scenario = try ForeignDepositFixture(eurPerUSD: "3")
        #expect(throws: DomainValidationError.invalidValue("deposit settlement evidence")) {
            try scenario.evaluate(declaredReturned: "33.34")
        }
    }

    // F421: a settlement without financial effect needs only its space.
    @Test func trashedSettlementWithTrashedExposureAndReturnEventDoesNotThrow() throws {
        let fixture = try RemainingDepositFixture()
        let finance = fixture.plan.finance
        let removed = try RecordMetadata(
            spaceID: finance.metadata.spaceID, createdAt: finance.metadata.createdAt,
            state: .trashed(removedAt: finance.metadata.createdAt))
        let cost = try fixture.plan.cost("Deposit", price: "100", kind: .deposit)
        let paid = try fixture.event("100", purpose: .depositExposure)
        let payment = try #require(paid.components.first)
        let part = try EventComponent(
            metadata: removed, purpose: .depositReturn, amount: Money("40", currency: .usd))
        let reference = ScopedReference<EventComponent>(spaceID: removed.spaceID, id: part.id)
        let movement = try AccountMovement(
            metadata: removed, component: reference, unit: finance.unit, amount: part.amount)
        let returned = try LedgerEvent(
            metadata: removed, dates: .init(financialDate: finance.day),
            content: .init(components: [part], movements: [movement]))
        let paidLink = try fixture.link(cost, actual: payment, share: "100")
        let trashedExposure = try DepositExposure(
            metadata: removed, cost: paidLink.cost, payment: paidLink.actual,
            amounts: .init(
                paid: paidLink.share, returned: Money("40", currency: .usd), retained: Money("0", currency: .usd),
                disputed: Money("0", currency: .usd)))
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [paidLink]
        records.exposures = [trashedExposure]
        let settlement = try PlanDepositSettlement(
            metadata: removed,
            basis: .init(
                exposure: .init(spaceID: removed.spaceID, id: trashedExposure.id), actual: reference,
                share: Money("40", currency: .usd), kind: .returned))
        records.depositSettlements = [settlement]
        let estimate = try fixture.plan.estimate([cost])
        let ledger = try fixture.ledger([paid, returned])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.plan.context, current: finance.basis)
        #expect(result.value?.refunded.value == .zero)
    }

    // F459: the first defect reported is the one of the smaller actual identifier, whatever the hash order.
    @Test(arguments: 0..<24)
    func firstDefectBelongsToTheSmallerActualIdentifier(index: Int) throws {
        let low = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(index + 1)))
        let high = UUID(uuid: (0xF0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(index + 1)))
        let capOnLow = index.isMultiple(of: 2)
        let expected: DomainValidationError = capOnLow ? .outOfRange("deposit settlement cap") : .currencyMismatch
        let scenario = try TwoDefectScenario(capReturn: capOnLow ? low : high, currencyReturn: capOnLow ? high : low)
        #expect(throws: expected) { try scenario.evaluate() }
    }

    // F456: bounded input.
    @Test(arguments: [10_000, 10_001])
    func inputSizeIsBounded(linkCount: Int) throws {
        let fixture = try RemainingPlanFixture()
        let item = try fixture.cost("Item", price: "100")
        let event = try fixture.finance.expense("1000")
        let part = try #require(event.components.first)
        let space = fixture.finance.metadata.spaceID
        let links = try (0..<linkCount).map { _ in
            try PlanActualLink(
                metadata: fixture.finance.metadata, cost: .init(spaceID: space, id: item.id),
                actual: .init(spaceID: space, id: part.id), share: Money("0.01", currency: .usd))
        }
        var records = PlanActualRecords()
        records.costs = [item]
        records.links = links
        let ledger = try LedgerBook(
            spaceID: space, accounts: [fixture.finance.account], units: [fixture.finance.unit],
            openings: [fixture.finance.opening], events: [event])
        let input = PlanActualInput(estimate: try fixture.estimate([item]), ledger: ledger, records: records)
        if linkCount <= 10_000 {
            let result = try PlanActualEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
            #expect(result.value?.grossPaid.value == ExactRational(try ExactDecimal("100")))
        } else {
            #expect(throws: DomainValidationError.outOfRange("plan calculation size")) {
                try PlanActualEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
            }
        }
    }
}

/// Two deposit exposures with returns of chosen identifiers: one settlement exceeds its return, the other
/// states its share in a currency that differs from the return.
private struct TwoDefectScenario {
    let fixture: RemainingDepositFixture
    let cost: CostComponent
    let events: [LedgerEvent]
    let records: PlanActualRecords

    init(capReturn: UUID, currencyReturn: UUID) throws {
        fixture = try RemainingDepositFixture()
        let finance = fixture.plan.finance
        let space = finance.metadata.spaceID
        cost = try fixture.plan.cost("Deposit", price: "200", kind: .deposit)
        var built: [LedgerEvent] = []
        var records = PlanActualRecords()
        records.costs = [cost]
        let defects = try [(capReturn, Money("60", currency: .usd)), (currencyReturn, Money("10", currency: .eur))]
        for (returnID, share) in defects {
            let paid = try fixture.event("100", purpose: .depositExposure)
            let payment = try #require(paid.components.first)
            let link = try fixture.link(cost, actual: payment, share: "100")
            let declared = share.currency == .usd ? "60" : "0"
            let exposure = try fixture.exposure(link, returned: declared)
            let part = try EventComponent(
                id: .init(returnID), metadata: finance.metadata, purpose: .depositReturn,
                amount: Money("50", currency: .usd))
            let movement = try AccountMovement(
                metadata: finance.metadata, component: .init(spaceID: space, id: part.id), unit: finance.unit,
                amount: part.amount)
            let returned = try LedgerEvent(
                metadata: finance.metadata, dates: .init(financialDate: finance.day),
                content: .init(components: [part], movements: [movement]))
            built += [paid, returned]
            records.links.append(link)
            records.exposures.append(exposure)
            records.depositSettlements.append(
                try PlanDepositSettlement(
                    metadata: finance.metadata,
                    basis: .init(
                        exposure: .init(spaceID: space, id: exposure.id),
                        actual: .init(spaceID: space, id: part.id), share: share, kind: .returned)))
        }
        events = built
        self.records = records
    }

    func evaluate() throws {
        let finance = fixture.plan.finance
        _ = try PlanActualEngine.evaluate(
            .init(estimate: try fixture.plan.estimate([cost]), ledger: try fixture.ledger(events), records: records),
            context: fixture.plan.context, current: finance.basis)
    }
}
