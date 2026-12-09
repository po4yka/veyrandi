import Foundation
import Testing
import VeyrandiCore

struct RemainingDepositTests {
    @Test(arguments: [false, true])
    func foreignSettlementUsesAcceptedEvidenceBeforeMarketValuation(advancedCutoff: Bool) throws {
        let fixture = try RemainingDepositFixture()
        let finance = fixture.plan.finance
        let cost = try fixture.plan.cost("Deposit", price: "300", kind: .deposit)
        let paid = try fixture.event("300", purpose: .depositExposure)
        let payment = try #require(paid.components.first)
        let foreign = try AccountUnit(metadata: finance.metadata, account: finance.unit.account, currency: .eur)
        let refund = try EventComponent(
            metadata: finance.metadata, purpose: .depositReturn, amount: Money("200", currency: .eur))
        let reference = ScopedReference(spaceID: finance.metadata.spaceID, id: refund.id)
        let movement = try AccountMovement(
            metadata: finance.metadata, component: reference, unit: foreign, amount: refund.amount)
        let accepted = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted settlement", date: finance.day))
        let later = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("1"),
            provenance: .init(source: "Later observation", date: finance.day.adding(days: 1)))
        let returned = try LedgerEvent(
            metadata: finance.metadata,
            dates: .init(financialDate: finance.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [refund], movements: [movement],
                annotations: .init(conversionRates: [accepted])))
        let paidLink = try fixture.link(cost, actual: payment, share: "300")
        let refundLink = try PlanActualLink(
            metadata: finance.metadata, cost: paidLink.cost, actual: reference, share: refund.amount)
        let exposure = try fixture.exposure(paidLink, returned: "100")
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [paidLink, refundLink]
        records.exposures = [exposure]
        let settlement = try PlanDepositSettlement(
            metadata: finance.metadata,
            basis: .init(
                exposure: .init(spaceID: finance.metadata.spaceID, id: exposure.id),
                actual: reference, share: refund.amount, kind: .returned))
        records.depositSettlements = [settlement]
        let market = try ExchangeRateBasis(
            pair: accepted.pair, rate: ExactDecimal("2"),
            provenance: .init(source: "Reporting market", date: finance.day))
        let context = try FinancialCalculationContext(
            basis: finance.basis, cutoff: advancedCutoff ? finance.day.adding(days: 2) : finance.day,
            reportingCurrency: .usd, rates: [market])
        let estimate = try PlanCostEngine.evaluate(
            .init(
                plan: fixture.plan.plan, variants: [fixture.plan.variant], selected: [fixture.plan.variant.id],
                components: [cost]), context: context, current: finance.basis)
        let ledger = try LedgerBook(
            spaceID: finance.metadata.spaceID, accounts: [finance.account], units: [finance.unit, foreign],
            openings: [finance.opening], events: [paid, returned])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records), context: context, current: finance.basis)
        #expect(result.value?.refundableExposure.value == ExactRational(try ExactDecimal("200")))
        #expect(result.value?.refunded.value == ExactRational(try ExactDecimal("100")))
        #expect(result.value?.netCashPaid.value == ExactRational(try ExactDecimal("200")))
        #expect(result.gaps.isEmpty)
        let inverse = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("2"),
            provenance: accepted.provenance)
        let laterContext = try FinancialCalculationContext(
            basis: finance.basis, cutoff: finance.day.adding(days: 2), reportingCurrency: .usd,
            rates: [market, later])
        for (evidence, evidenceContext) in [([inverse], context), ([], context), ([], laterContext)] {
            let evidenceEstimate = try PlanCostEngine.evaluate(
                .init(
                    plan: fixture.plan.plan, variants: [fixture.plan.variant],
                    selected: [fixture.plan.variant.id], components: [cost]),
                context: evidenceContext, current: finance.basis)
            let revised = try LedgerEvent(
                id: returned.id, metadata: returned.metadata, dates: returned.dates,
                content: .init(
                    components: returned.components, movements: returned.movements,
                    annotations: .init(conversionRates: evidence)))
            let revisedLedger = try LedgerBook(
                spaceID: finance.metadata.spaceID, accounts: [finance.account], units: [finance.unit, foreign],
                openings: [finance.opening], events: [paid, revised])
            let recalculated = try PlanActualEngine.evaluate(
                .init(estimate: evidenceEstimate, ledger: revisedLedger, records: records),
                context: evidenceContext, current: finance.basis)
            if evidence.isEmpty {
                #expect(!recalculated.gaps.isEmpty)
                #expect(recalculated.value?.variance == nil)
            } else {
                #expect(recalculated.value?.refundableExposure == result.value?.refundableExposure)
                #expect(recalculated.gaps.isEmpty)
            }
        }
    }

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
            metadata: fixture.finance.metadata,
            dates: .init(financialDate: fixture.finance.day, recordedAt: Date(timeIntervalSince1970: 0)),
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
