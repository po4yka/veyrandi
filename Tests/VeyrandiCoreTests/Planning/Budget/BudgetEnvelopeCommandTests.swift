import Foundation
import Testing
import VeyrandiCore

@Suite("Budget envelope plans and commands")
struct BudgetEnvelopeCommandTests {
    private func closing(_ plan: BudgetPlan, fixture: BudgetEnvelopeFixture) throws -> BudgetPlan {
        let first = plan.periods[0]
        let closed = try BudgetPeriod(
            id: first.id, metadata: first.metadata, budget: first.budget,
            definition: .init(
                dates: first.definition.dates, limit: first.definition.limit, rollover: first.definition.rollover,
                closedSnapshot: .init(spaceID: fixture.space, id: .init())))
        return try BudgetPlan(
            budget: plan.budget, schedule: plan.schedule, periods: [closed] + plan.periods.dropFirst(),
            rules: plan.rules, limitMoves: plan.limitMoves)
    }

    private func command(
        _ plan: BudgetPlan, fixture: BudgetEnvelopeFixture, revision: Revision?, digest: String
    ) throws -> LedgerCommand {
        let expected = revision.map {
            [ExpectedLedgerRevision(target: .budget(fixture.reference), revision: $0)]
        }
        return try LedgerCommand(
            identity: .init(payloadDigest: digest, expectedRevisions: expected ?? []),
            operations: [.budget(plan)], authorDeviceID: UUID())
    }

    private func budget(_ fixture: BudgetEnvelopeFixture, state: LifecycleState) throws -> Budget {
        try Budget(
            id: fixture.budget.id,
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant, state: state),
            definition: fixture.budget.definition)
    }

    @Test func makeKeepsMovesOfRetainedPeriodsAndEnvelopes() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let plan = try fixture.plan(rules: rules) { base in
            [
                try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5"),
                try fixture.move(in: base.periods[1], from: rules[0], to: rules[2], "7"),
            ]
        }
        let same = try BudgetPlan.make(budget: plan.budget, schedule: plan.schedule, retaining: plan)
        #expect(same.limitMoves == plan.limitMoves)
        #expect(same.rules == plan.rules)

        let shorter = try BudgetPlan.make(
            budget: plan.budget, schedule: fixture.schedule(limit: "400", days: 13), retaining: plan)
        #expect(shorter.limitMoves == [plan.limitMoves[0]])

        let withoutEatingOut = try BudgetPlan.make(
            budget: plan.budget, schedule: fixture.schedule(limit: "280"), retaining: plan,
            rules: [rules[0], rules[2]])
        #expect(withoutEatingOut.limitMoves == [plan.limitMoves[1]])
        #expect(withoutEatingOut.rules == [rules[0], rules[2]])
    }

    @Test func makeCannotDropAMoveOfAClosedPeriod() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let open = try fixture.plan(rules: rules) { base in
            [try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5")]
        }
        let plan = try closing(open, fixture: fixture)
        #expect(throws: DomainValidationError.invalidState("closed budget period requires review")) {
            try BudgetPlan.make(
                budget: plan.budget, schedule: fixture.schedule(limit: "280"), retaining: plan,
                rules: [rules[0], rules[2]])
        }
        let kept = try BudgetPlan.make(budget: plan.budget, schedule: plan.schedule, retaining: plan)
        #expect(kept.limitMoves == plan.limitMoves)
    }

    @Test func commandAppendsAMoveAndKeepsClosedPeriodMoves() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let open = try fixture.plan(rules: rules) { base in
            [try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5")]
        }
        let closed = try closing(open, fixture: fixture)
        let book = try fixture.book(closed)

        let cover = try BudgetPlan(
            budget: closed.budget, schedule: closed.schedule, periods: closed.periods, rules: rules,
            limitMoves: closed.limitMoves + [fixture.move(in: closed.periods[1], from: rules[2], to: rules[1], "10")])
        let covered = try book.applying(
            command(cover, fixture: fixture, revision: .initial, digest: "cover"), at: fixture.instant)
        let saved = try #require(covered.book.planning.budgets.first)
        #expect(saved.limitMoves.map(\.id) == cover.limitMoves.map(\.id))
        let capacity = try saved.envelopeCapacity(rule: rules[1].id, period: saved.periods[1].id)
        #expect(capacity == (try fixture.money("130")))

        let dropped = try BudgetPlan(
            budget: closed.budget, schedule: closed.schedule, periods: closed.periods, rules: rules, limitMoves: [])
        #expect(throws: DomainValidationError.invalidState("closed budget period requires review")) {
            try book.applying(
                command(dropped, fixture: fixture, revision: .initial, digest: "drop closed"), at: fixture.instant)
        }
        let changed = try BudgetPlan(
            budget: closed.budget, schedule: closed.schedule, periods: closed.periods, rules: rules,
            limitMoves: [
                fixture.move(in: closed.periods[0], from: rules[0], to: rules[1], "6", id: closed.limitMoves[0].id)
            ])
        #expect(throws: DomainValidationError.invalidState("closed budget period requires review")) {
            try book.applying(
                command(changed, fixture: fixture, revision: .initial, digest: "change closed"), at: fixture.instant)
        }
    }

    @Test func envelopeCategoryMustExistInTheBook() throws {
        let fixture = try BudgetEnvelopeFixture()
        let plan = try fixture.plan(rules: fixture.envelopes())
        let book = try LedgerBook(spaceID: fixture.space)
        #expect(throws: DomainValidationError.missingReference("budget category")) {
            try book.applying(command(plan, fixture: fixture, revision: nil, digest: "create"), at: fixture.instant)
        }
    }

    @Test func envelopeCategoryCannotBeAnAncestorOfAnotherEnvelopeCategory() throws {
        let fixture = try BudgetEnvelopeFixture()
        let bakery = try VeyrandiCore.Category(
            metadata: fixture.metadata, name: "Bakery",
            parent: .init(
                spaceID: fixture.space,
                id: fixture.groceries.id), color: .housing)
        let bread = try VeyrandiCore.Category(
            metadata: fixture.metadata, name: "Bread", parent: .init(spaceID: fixture.space, id: bakery.id),
            color: .housing)
        let categories = fixture.categories + [bakery, bread]
        for (parent, child) in [(fixture.groceries, bakery), (fixture.groceries, bread)] {
            let plan = try fixture.plan(rules: [
                try fixture.envelope(parent, "250"), try fixture.envelope(child, "150", rank: 1),
            ])
            #expect(throws: DomainValidationError.invalidValue("budget envelope category")) {
                try LedgerBook(
                    spaceID: fixture.space, catalog: .init(categories: categories), planning: .init(budgets: [plan]))
            }
        }
        let siblings = try fixture.plan(rules: [
            try fixture.envelope(bakery, "250"), try fixture.envelope(fixture.eatingOut, "150", rank: 1),
        ])
        let book = try LedgerBook(
            spaceID: fixture.space, catalog: .init(categories: categories), planning: .init(budgets: [siblings]))
        #expect(book.planning.budgets == [siblings])
    }

    @Test func archivedBudgetCanBeRestoredAndArchivedAgain() throws {
        let fixture = try BudgetEnvelopeFixture()
        let rules = try fixture.envelopes()
        let plan = try fixture.plan(rules: rules) { base in
            [try fixture.move(in: base.periods[0], from: rules[0], to: rules[1], "5")]
        }
        var book = try fixture.book(plan)
        let states: [LifecycleState] = [.archived, .active, .archived]
        for (offset, state) in states.enumerated() {
            let current = try #require(book.planning.budgets.first)
            let next = try BudgetPlan(
                budget: budget(fixture, state: state), schedule: plan.schedule, periods: plan.periods,
                rules: plan.rules, limitMoves: plan.limitMoves)
            let instant = fixture.instant.addingTimeInterval(TimeInterval(offset + 1))
            book = try book.applying(
                command(next, fixture: fixture, revision: current.budget.metadata.revision, digest: "state \(offset)"),
                at: instant
            ).book
            let saved = try #require(book.planning.budgets.first)
            #expect(saved.budget.metadata.state == state)
            #expect(saved.limitMoves.map(\.id) == plan.limitMoves.map(\.id))
        }
        let trashed = try BudgetPlan(
            budget: budget(fixture, state: .trashed(removedAt: fixture.instant)), schedule: plan.schedule,
            periods: plan.periods, rules: plan.rules, limitMoves: plan.limitMoves)
        let current = try #require(book.planning.budgets.first)
        #expect(throws: DomainValidationError.invalidState("direct removed record")) {
            try book.applying(
                command(trashed, fixture: fixture, revision: current.budget.metadata.revision, digest: "trash"),
                at: fixture.instant.addingTimeInterval(10))
        }
    }
}
