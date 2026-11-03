import Foundation
import Testing
import VeyrandiCore

@Suite("Budget limit moves")
struct BudgetLimitMoveTests {
    @Test func moveChangesTwoEnvelopeCapacitiesForOnePeriodOnly() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let plan = try fixture.plan(rules: rules) { base in
            [try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5")]
        }
        let first = plan.periods[0].id
        let second = plan.periods[1].id
        #expect(try plan.envelopeCapacity(rule: rules[0].id, period: first) == (try fixture.money("245")))
        #expect(try plan.envelopeCapacity(rule: rules[1].id, period: first) == (try fixture.money("125")))
        #expect(try plan.envelopeCapacity(rule: rules[2].id, period: first) == (try fixture.money("30")))
        #expect(try plan.envelopeCapacity(rule: rules[0].id, period: second) == (try fixture.money("250")))
        #expect(plan.schedule.limit == (try fixture.money("400")))
        #expect(throws: DomainValidationError.missingReference("budget period")) {
            try plan.envelopeCapacity(rule: rules[0].id, period: .init())
        }
    }

    @Test func moveAmountIsPositiveWithEntryPrecisionAndTwoEnvelopes() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let period = try fixture.plan(rules: rules).periods[0]
        #expect(throws: DomainValidationError.invalidValue("positive money required")) {
            try fixture.move(in: period, from: rules[0], to: rules[1], "0")
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try fixture.move(in: period, from: rules[0], to: rules[1], "0.001")
        }
        #expect(throws: DomainValidationError.invalidValue("budget limit move route")) {
            try fixture.move(in: period, from: rules[0], to: rules[0], "5")
        }
    }

    @Test func moveNamesAnExistingPeriodAndEnvelopes() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let stranger = try fixture.envelope(fixture.groceries, "1")
        #expect(throws: DomainValidationError.missingReference("budget limit move period")) {
            try fixture.plan(rules: rules) { base in
                let other = try BudgetPeriod(
                    metadata: fixture.metadata, budget: fixture.reference, definition: base.periods[0].definition)
                return [try fixture.move(in: other, from: rules[0], to: rules[1], "5")]
            }
        }
        #expect(throws: DomainValidationError.missingReference("budget limit move envelope")) {
            try fixture.plan(rules: rules) { base in
                [try fixture.move(in: base.periods[0], from: stranger, to: rules[1], "5")]
            }
        }
        #expect(throws: DomainValidationError.invalidValue("budget limit move without envelopes")) {
            try fixture.plan(rules: [], limit: "400") { base in
                [try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5")]
            }
        }
    }

    @Test func moveCannotMakeAnEnvelopeCapacityNegative() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        #expect(throws: DomainValidationError.outOfRange("budget envelope capacity")) {
            try fixture.plan(rules: rules) { base in
                [try fixture.move(in: base.periods[0], from: rules[2], to: rules[0], "30.01")]
            }
        }
        let emptied = try fixture.plan(rules: rules) { base in
            [
                try fixture.move(in: base.periods[0], from: rules[2], to: rules[0], "20"),
                try fixture.move(in: base.periods[0], from: rules[2], to: rules[1], "10"),
            ]
        }
        #expect(try emptied.envelopeCapacity(rule: rules[2].id, period: emptied.periods[0].id).isZero)
    }

    @Test func moveIdentityCurrencyAndOwnerAreChecked() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try fixture.plan(rules: rules) { base in
                let id = EntityID<BudgetLimitMove>()
                return [
                    try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5", id: id),
                    try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "1", id: id),
                ]
            }
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try fixture.plan(rules: rules) { base in
                [
                    try BudgetLimitMove(
                        metadata: fixture.metadata, budget: fixture.reference, period: base.periods[0].id,
                        source: rules[0].id, destination: rules[1].id, money: fixture.money("5", .usd)),
                ]
            }
        }
        #expect(throws: DomainValidationError.missingReference("budget limit move owner")) {
            try fixture.plan(rules: rules) { base in
                [
                    try BudgetLimitMove(
                        metadata: fixture.metadata, budget: .init(spaceID: fixture.space, id: .init()),
                        period: base.periods[0].id, source: rules[0].id, destination: rules[1].id,
                        money: fixture.money("5")),
                ]
            }
        }
    }
}
