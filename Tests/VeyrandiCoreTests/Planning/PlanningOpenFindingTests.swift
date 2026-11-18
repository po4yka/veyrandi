import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Repeating payment current terms")
struct RepeatingPaymentCurrentTermsTests {
    /// Terms of 100 from 2026-10-01 and of 120 from 2027-01-01.
    private func plan(lastDay: FinancialDate?) throws -> RepeatingPaymentPlan {
        let finance = try FinancialEngineFixture()
        let space = finance.metadata.spaceID
        func terms(_ start: FinancialDate, _ end: FinancialDate) throws -> RecurrenceTerms {
            try RecurrenceTerms(
                metadata: finance.metadata, effective: .init(start: start, end: end),
                settings: .init(schedule: .monthly(every: 1, day: 1), clock: .init(timeZoneIdentifier: "UTC")))
        }
        let first = try terms(finance.day, FinancialDate(year: 2026, month: 12, day: 31))
        let second = try terms(
            FinancialDate(year: 2027, month: 1, day: 1), FinancialDate(year: 2027, month: 9, day: 30))
        let rule = try RecurrenceRule(
            metadata: finance.metadata, name: "Rent",
            terms: [.init(spaceID: space, id: first.id), .init(spaceID: space, id: second.id)])
        let payment = try RepeatingPayment(
            metadata: finance.metadata, rule: .init(spaceID: space, id: rule.id), lastDay: lastDay)
        func paymentTerms(_ value: RecurrenceTerms, _ amount: String) throws -> RepeatingPaymentTerms {
            try RepeatingPaymentTerms(
                recurrence: .init(terms: value, anchor: value.effective.start),
                amount: Money(amount, currency: .usd), isEstimate: false, account: finance.reference, category: nil,
                note: nil)
        }
        // The later terms come first, so the result does not depend on the stored order.
        return try RepeatingPaymentPlan(
            payment: payment, rule: rule, terms: [paymentTerms(second, "120"), paymentTerms(first, "100")])
    }

    @Test func thePaymentWithoutALastDayUsesTheLatestTerms() throws {
        #expect(try plan(lastDay: nil).currentTerms?.amount == (try Money("120", currency: .usd)))
    }

    @Test func termsThatStartAfterTheLastDayAreNotCurrent() throws {
        let ended = try plan(lastDay: FinancialDate(year: 2026, month: 11, day: 15))
        #expect(ended.currentTerms?.amount == (try Money("100", currency: .usd)))
    }
}

@Suite("Budget envelope moves and lineage")
struct BudgetEnvelopeOpenFindingTests {
    @Test func retainedMovesKeepOnlyMovesOfKeptPeriodsAndEnvelopes() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let plan = try fixture.plan(rules: rules) { base in
            [try fixture.move(in: try #require(base.periods.first), from: rules[0], to: rules[1], "50")]
        }
        #expect(try BudgetPlan.retainedMoves(nil, periods: plan.periods, rules: rules).isEmpty)
        #expect(try BudgetPlan.retainedMoves(plan, periods: plan.periods, rules: rules) == plan.limitMoves)
        // The destination envelope is gone.
        #expect(try BudgetPlan.retainedMoves(plan, periods: plan.periods, rules: [rules[0], rules[2]]).isEmpty)
        // The period of the move is gone.
        #expect(try BudgetPlan.retainedMoves(plan, periods: Array(plan.periods.dropFirst()), rules: rules).isEmpty)
    }

    @Test func anEnvelopeCannotUseACategoryBelowAnotherEnvelope() throws {
        let fixture = try BudgetEnvelopeFixture()
        let bakery = try VeyrandiCore.Category(
            metadata: fixture.metadata, name: "Bakery", parent: .init(spaceID: fixture.space, id: fixture.groceries.id),
            color: .housing)
        let lookup = Dictionary(uniqueKeysWithValues: (fixture.categories + [bakery]).map { ($0.id, $0) })
        let nested = try fixture.plan(rules: [
            fixture.envelope(fixture.groceries, "250"), fixture.envelope(bakery, "150"),
        ])
        #expect(throws: DomainValidationError.invalidValue("budget envelope category")) {
            try PlanningCatalog.validateEnvelopeLineage(nested, categories: lookup)
        }
        let siblings = try fixture.plan(rules: fixture.envelopes())
        try PlanningCatalog.validateEnvelopeLineage(siblings, categories: lookup)
    }

    /// N8: a rule without financial effect is no envelope.
    @Test func aTrashedRuleIsNoEnvelope() throws {
        let fixture = try BudgetEnvelopeFixture()
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.space, createdAt: fixture.instant, state: .trashed(removedAt: fixture.instant))
        let trashed = try BudgetRule(
            metadata: removed, budget: fixture.reference, rank: 0,
            selection: .init(categories: [.init(spaceID: fixture.space, id: fixture.transport.id)]),
            limit: fixture.money("50"))
        let rules = try fixture.envelopes()
        // The trashed rule shares a category and adds 50; neither counts, so the total stays 400.
        let plan = try fixture.plan(rules: rules + [trashed]) { base in
            [try fixture.move(in: try #require(base.periods.first), from: trashed, to: rules[0], "20")]
        }
        let first = try #require(plan.periods.first)
        #expect(try plan.envelopeCapacity(rule: rules[0].id, period: first.id) == (try fixture.money("250")))
        #expect(throws: DomainValidationError.missingReference("budget envelope")) {
            try plan.envelopeCapacity(rule: trashed.id, period: first.id)
        }
    }
}

@Suite("Received cash assignment review day")
struct ReceivedCashAssignmentDayTests {
    private func review(zone: String) throws -> ReceivedCashAssignment {
        let basis = try executionBasis()
        let allocation = try #require(try fundedRecords(basis: basis).allocations.first)
        return try ReceivedCashAssignment(
            basis: basis, cutoff: executionDay(5), currency: .eur, allocation: allocation, timeZoneIdentifier: zone)
    }

    @Test func theReviewDayIsTheDayInTheReviewZone() throws {
        // 2026-10-04 11:30 UTC is 2026-10-05 00:30 in Auckland.
        let instant = Date(timeIntervalSince1970: 1_791_113_400)
        try review(zone: "Pacific/Auckland").requireCurrentDay(at: instant)
        #expect(throws: DomainValidationError.invalidState("funding assignment review date changed")) {
            try review(zone: "UTC").requireCurrentDay(at: instant)
        }
    }

    @Test func anUnknownZoneIsRejected() throws {
        #expect(throws: DomainValidationError.invalidValue("funding financial timezone")) {
            try review(zone: "Mars/Phobos")
        }
    }
}
