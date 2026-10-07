import Testing
import VeyrandiCore

/// A 100 USD deposit paid on the fixture day and a foreign (EUR) return of the whole deposit.
/// `eurPerUSD` is the accepted conversion evidence stored on the return event (nil means no evidence).
struct ForeignDepositFixture {
    let base: RemainingDepositFixture
    let cost: CostComponent
    let paid: LedgerEvent
    let returned: LedgerEvent
    let foreign: AccountUnit
    let paidLink: PlanActualLink
    let refundLink: PlanActualLink
    let refundReference: ScopedReference<EventComponent>
    let context: FinancialCalculationContext
    var finance: FinancialEngineFixture { base.plan.finance }

    init(returnDayOffset: Int = 0, eurPerUSD: String? = "3", returnedEUR: String = "100") throws {
        base = try RemainingDepositFixture()
        let finance = base.plan.finance
        cost = try base.plan.cost("Deposit", price: "100", kind: .deposit)
        paid = try base.event("100", purpose: .depositExposure)
        foreign = try AccountUnit(metadata: finance.metadata, account: finance.unit.account, currency: .eur)
        let refund = try EventComponent(
            metadata: finance.metadata, purpose: .depositReturn, amount: Money(returnedEUR, currency: .eur))
        refundReference = ScopedReference(spaceID: finance.metadata.spaceID, id: refund.id)
        let movement = try AccountMovement(
            metadata: finance.metadata, component: refundReference, unit: foreign, amount: refund.amount)
        let rates = try eurPerUSD.map { rate in
            try ExchangeRateBasis(
                pair: .init(source: .usd, destination: .eur), rate: ExactDecimal(rate),
                provenance: .init(source: "Accepted settlement", date: finance.day))
        }
        returned = try LedgerEvent(
            metadata: finance.metadata, dates: .init(financialDate: finance.day.adding(days: returnDayOffset)),
            content: .init(
                components: [refund], movements: [movement],
                annotations: .init(conversionRates: rates.map { [$0] } ?? [])))
        let payment = try #require(paid.components.first)
        paidLink = try base.link(cost, actual: payment, share: "100")
        refundLink = try PlanActualLink(
            metadata: finance.metadata, cost: paidLink.cost, actual: refundReference, share: refund.amount)
        let market = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Reporting market", date: finance.day))
        context = try FinancialCalculationContext(
            basis: finance.basis, cutoff: finance.day, reportingCurrency: .usd, rates: [market])
    }

    func evaluate(declaredReturned: String) throws -> FinancialCalculationResult<PlanActualCalculation> {
        let exposure = try DepositExposure(
            metadata: finance.metadata, cost: paidLink.cost, payment: paidLink.actual,
            amounts: .init(
                paid: paidLink.share, returned: Money(declaredReturned, currency: .usd),
                retained: Money("0", currency: .usd), disputed: Money("0", currency: .usd)))
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links = [paidLink, refundLink]
        records.exposures = [exposure]
        let settlement = try PlanDepositSettlement(
            metadata: finance.metadata,
            basis: .init(
                exposure: .init(spaceID: finance.metadata.spaceID, id: exposure.id),
                actual: refundReference, share: refundLink.share, kind: .returned))
        records.depositSettlements = [settlement]
        let estimate = try PlanCostEngine.evaluate(
            .init(
                plan: base.plan.plan, variants: [base.plan.variant], selected: [base.plan.variant.id],
                components: [cost]), context: context, current: finance.basis)
        let ledger = try LedgerBook(
            spaceID: finance.metadata.spaceID, accounts: [finance.account], units: [finance.unit, foreign],
            openings: [finance.opening], events: [paid, returned])
        return try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records), context: context, current: finance.basis)
    }
}
