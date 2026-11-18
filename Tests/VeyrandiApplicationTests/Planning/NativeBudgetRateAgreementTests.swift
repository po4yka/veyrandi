import Testing
import VeyrandiApplication
import VeyrandiCore

/// Every figure of one budget converts foreign-currency spending at the same rates, so the pace, the lead, the bar,
/// and the envelopes agree.
struct NativeBudgetRateAgreementTests {
    @Test func theLeadTheBarAndTheEnvelopesConvertAsThePaceDoes() throws {
        let fixture = try NativeBudgetPaceFixture()
        let food = try fixture.category("Food")
        let plan = try fixture.plan(limit: "400")
        let reference = ScopedReference<Budget>(spaceID: fixture.space, id: plan.budget.id)
        let rule = try BudgetRule(
            metadata: fixture.metadata, budget: reference, rank: 0,
            selection: .init(categories: [food.reference]), limit: fixture.eur("400"))
        let budget = try BudgetPlan(
            budget: plan.budget, schedule: plan.schedule, periods: plan.periods, rules: [rule])
        let read = try fixture.read(
            budget, [fixture.record("100", unit: fixture.dollarUnit, category: food, 9, 5)],
            categories: [food.record])
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Manual", date: fixture.day(9, 1), manualOverride: true))
        let today = try fixture.day(9, 24)
        let period = try fixture.period(budget, 9)

        let pace = try NativeBudgetPace.make(plan: budget, period: period, read: read, today: today, rates: [rate])
        #expect(pace.spent?.money == (try fixture.eur("50")))
        let lead = try #require(NativePlanningLead.make(read: read, today: today, rates: [rate]))
        #expect(lead.spent.money == (try fixture.eur("50")))
        let bar = try #require(NativeBudgetBarShares.rows(read: read, today: today, rates: [rate])[budget.budget.id])
        #expect(bar.spent?.money == (try fixture.eur("50")))
        let envelopes = try NativeBudgetEnvelopeAnalysis.envelopes(
            budget, period: period, read: read, cutoff: today, rates: [rate])
        #expect(envelopes.first?.spent == (try fixture.eur("50")))

        // Without a rate every figure is unavailable, never a partial amount.
        #expect(NativePlanningLead.make(read: read, today: today) == nil)
        #expect(NativeBudgetBarShares.rows(read: read, today: today)[budget.budget.id]?.spent == nil)
        #expect(
            try NativeBudgetEnvelopeAnalysis.envelopes(budget, period: period, read: read, cutoff: today)
                .first?.spent == nil)
    }
}
