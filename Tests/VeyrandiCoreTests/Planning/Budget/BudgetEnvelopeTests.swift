import Foundation
import Testing
import VeyrandiCore

@Suite("Budget envelopes")
struct BudgetEnvelopeTests {
    @Test func envelopeLimitsMakeTheBudgetLimit() throws {
        let fixture = try BudgetEnvelopeFixture()
        let plan = try fixture.plan(rules: fixture.envelopes())
        #expect(plan.hasEnvelopes)
        #expect(plan.schedule.limit == (try fixture.money("400")))
        let first = try #require(plan.periods.first)
        #expect(try plan.envelopeCapacity(rule: plan.rules[0].id, period: first.id) == (try fixture.money("250")))
    }

    @Test func envelopeTotalMustEqualTheBudgetLimit() throws {
        let fixture = try BudgetEnvelopeFixture()
        #expect(throws: DomainValidationError.invalidValue("budget envelope total")) {
            try fixture.plan(rules: fixture.envelopes(), limit: "399.99")
        }
        #expect(throws: DomainValidationError.invalidValue("budget envelope total")) {
            try fixture.plan(rules: fixture.envelopes(), limit: nil)
        }
    }

    @Test func envelopeCategoriesAreUnique() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = [try fixture.envelope(fixture.groceries, "250"), try fixture.envelope(fixture.groceries, "150")]
        #expect(throws: DomainValidationError.invalidValue("budget envelope category")) {
            try fixture.plan(rules: rules)
        }
    }

    @Test func everyRuleOfAnEnvelopePlanIsAnEnvelope() throws {
        let fixture = try BudgetEnvelopeFixture()
        let plain = try fixture.envelope(fixture.transport, nil)
        let mixed = [try fixture.envelope(fixture.groceries, "400"), plain]
        #expect(throws: DomainValidationError.invalidValue("budget envelope shape")) {
            try fixture.plan(rules: mixed)
        }
        let twoCategories = try BudgetRule(
            metadata: fixture.metadata, budget: fixture.reference, rank: 0,
            selection: .init(categories: [
                .init(spaceID: fixture.space, id: fixture.groceries.id),
                .init(spaceID: fixture.space, id: fixture.transport.id),
            ]), limit: fixture.money("400"))
        #expect(throws: DomainValidationError.invalidValue("budget envelope shape")) {
            try fixture.plan(rules: [twoCategories])
        }
        let excluded = try BudgetRule(
            metadata: fixture.metadata, budget: fixture.reference, rank: 0,
            selection: .init(categories: [.init(spaceID: fixture.space, id: fixture.groceries.id)], excluded: true),
            limit: fixture.money("400"))
        #expect(throws: DomainValidationError.invalidValue("budget envelope shape")) {
            try fixture.plan(rules: [excluded])
        }
    }

    @Test func envelopeLimitUsesTheBudgetCurrencyAndEntryPrecision() throws {
        let fixture = try BudgetEnvelopeFixture()
        let dollars = try BudgetRule(
            metadata: fixture.metadata, budget: fixture.reference, rank: 0,
            selection: .init(categories: [.init(spaceID: fixture.space, id: fixture.groceries.id)]),
            limit: fixture.money("400", .usd))
        #expect(throws: DomainValidationError.currencyMismatch) { try fixture.plan(rules: [dollars]) }
        #expect(throws: DomainValidationError.precisionLoss) { try fixture.envelope(fixture.groceries, "1.001") }
        #expect(throws: DomainValidationError.outOfRange("negative amount")) {
            try fixture.envelope(fixture.groceries, "-1")
        }
    }

    @Test func cashBudgetRuleHasNoLimit() throws {
        let fixture = try BudgetEnvelopeFixture(mode: .cashAssignment)
        let schedule = try fixture.schedule(limit: nil)
        let scheduled = try BudgetPlan.make(
            budget: fixture.budget, schedule: schedule, fundingTarget: .init(spaceID: fixture.space, id: .init()))
        #expect(throws: DomainValidationError.invalidValue("cash budget rule limit")) {
            try BudgetPlan(
                budget: fixture.budget, schedule: schedule, periods: scheduled.periods,
                rules: [fixture.envelope(fixture.groceries, "0")], fundingTarget: scheduled.fundingTarget)
        }
    }

    @Test func envelopeLimitMustBeAboveZero() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = [try fixture.envelope(fixture.groceries, "0"), try fixture.envelope(fixture.eatingOut, "400")]
        #expect(throws: DomainValidationError.outOfRange("budget envelope limit")) {
            try fixture.plan(rules: rules)
        }
        let cent = [try fixture.envelope(fixture.groceries, "0.01"), try fixture.envelope(fixture.eatingOut, "399.99")]
        #expect(try fixture.plan(rules: cent).hasEnvelopes)
    }

    @Test func budgetWithoutEnvelopesKeepsOneLimit() throws {
        let fixture = try BudgetEnvelopeFixture()
        let plan = try fixture.plan(rules: [], limit: "150")
        #expect(!plan.hasEnvelopes)
        let first = try #require(plan.periods.first)
        #expect(throws: DomainValidationError.missingReference("budget envelope")) {
            try plan.envelopeCapacity(rule: .init(), period: first.id)
        }
    }
}
