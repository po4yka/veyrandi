import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetCoverTests {
    @Test func donorsHaveRemainingCapacityAndTheSuggestionIsTheOverspend() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let period = try fixture.september(plan)
        let destination = try fixture.rule(plan, fixture.eatingOut).id
        let donors = try NativeBudgetCoverPreparation.donors(
            plan, period: period, destination: destination, read: read, cutoff: fixture.today)
        #expect(donors.map(\.name) == ["Groceries", "Transport"])
        #expect(donors.map(\.remaining) == [try fixture.eur("6.90"), try fixture.eur("30")])
        let figures = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: period, read: read, cutoff: fixture.today)
        #expect(NativeBudgetCoverPreparation.suggestedAmount(figures[1]) == (try fixture.eur("48.40")))
        #expect(NativeBudgetCoverPreparation.suggestedAmount(figures[0]) == nil)
    }

    @Test func availableRoundsDownSoTheShownAmountCanMove() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let tie = MoneyCalculations.quantity(try Money("6.915", currency: .eur))
        #expect(try NativeBudgetAnalysis.displayAmount(tie).money == (try fixture.eur("6.92")))
        #expect(try NativeBudgetAnalysis.availableAmount(tie) == (try fixture.eur("6.91")))
        let below = MoneyCalculations.quantity(try Money("0.004", currency: .eur))
        #expect(try NativeBudgetAnalysis.availableAmount(below) == (try fixture.eur("0")))
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let donors = try NativeBudgetCoverPreparation.donors(
            plan, period: try fixture.september(plan), destination: try fixture.rule(plan, fixture.eatingOut).id,
            read: read, cutoff: fixture.today)
        #expect(donors.map(\.available) == [try fixture.eur("6.90"), try fixture.eur("30")])
    }

    @Test func coverMovesFiveForThisPeriodOnly() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let period = try fixture.september(plan)
        let groceries = try fixture.rule(plan, fixture.groceries).id
        let eatingOut = try fixture.rule(plan, fixture.eatingOut).id
        let input = NativeBudgetCoverInput(plan: plan, period: period, destination: eatingOut)
        let cover = try NativeBudgetCoverPreparation.prepare(
            input, source: groceries, amount: fixture.eur("5"), read: read, deviceID: fixture.device,
            at: fixture.instant, cutoff: fixture.today)
        #expect(cover.source.capacity == (try fixture.eur("250")))
        #expect(cover.destination.capacity == (try fixture.eur("120")))
        #expect(cover.sourceAfter == (try fixture.eur("245")))
        #expect(cover.destinationAfter == (try fixture.eur("125")))
        #expect(cover.total == (try fixture.eur("400")))
        #expect(cover.prepared.command.identity.operationID == input.operationID)
        #expect(cover.prepared.command.operations.count == 1)
        let saved = try fixture.applying(cover.prepared, to: read, at: fixture.instant)
        let accepted = try #require(saved.ledger.planning.budgets.first)
        #expect(accepted == cover.prepared.plan)
        #expect(accepted.limitMoves.map(\.id) == [input.moveID])
        #expect(saved.ledger.events == read.ledger.events)
        #expect(saved.ledger.openings == read.ledger.openings)
        let october = try #require(plan.periods.last)
        #expect(try accepted.envelopeCapacity(rule: groceries, period: october.id) == fixture.eur("250"))
    }

    @Test func coverRejectsInvalidAmountsAndStaleReads() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let period = try fixture.september(plan)
        let groceries = try fixture.rule(plan, fixture.groceries).id
        let eatingOut = try fixture.rule(plan, fixture.eatingOut).id
        let input = NativeBudgetCoverInput(plan: plan, period: period, destination: eatingOut)
        let cases: [(EntityID<BudgetRule>, Money, DomainValidationError)] = [
            (groceries, try fixture.eur("6.91"), .outOfRange("budget envelope remaining")),
            (groceries, try fixture.eur("0"), .invalidValue("positive money required")),
            (groceries, try Money("5", currency: .usd), .currencyMismatch),
            (groceries, try fixture.eur("5.001"), .precisionLoss),
            (eatingOut, try fixture.eur("5"), .invalidValue("budget limit move route")),
        ]
        for (source, amount, error) in cases {
            #expect(throws: error) {
                try NativeBudgetCoverPreparation.prepare(
                    input, source: source, amount: amount, read: read, deviceID: fixture.device, at: fixture.instant,
                    cutoff: fixture.today)
            }
        }
        let first = try NativeBudgetCoverPreparation.prepare(
            input, source: groceries, amount: fixture.eur("5"), read: read, deviceID: fixture.device,
            at: fixture.instant, cutoff: fixture.today)
        let moved = try fixture.applying(first.prepared, to: read, at: fixture.instant)
        // The read of the first Cover has 1.90 left in Groceries.
        let again = NativeBudgetCoverInput(plan: first.prepared.plan, period: period, destination: eatingOut)
        #expect(throws: DomainValidationError.outOfRange("budget envelope remaining")) {
            try NativeBudgetCoverPreparation.prepare(
                again, source: groceries, amount: fixture.eur("5"), read: moved, deviceID: fixture.device,
                at: fixture.instant, cutoff: fixture.today)
        }
        // The prepared command names the earlier revision, so it cannot apply on the newer book.
        #expect(throws: DomainValidationError.conflict) {
            try moved.ledger.applying(
                NativeBudgetCoverPreparation.prepare(
                    NativeBudgetCoverInput(plan: plan, period: period, destination: eatingOut), source: groceries,
                    amount: fixture.eur("1"), read: read, deviceID: fixture.device, at: fixture.instant,
                    cutoff: fixture.today
                ).prepared.command, at: fixture.instant)
        }
    }

    @Test func coverNeedsAnActiveEnvelopeBudget() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let single = try BudgetPlan.make(budget: fixture.budget, schedule: fixture.schedule(limit: "400"))
        let read = try fixture.read(fixture.book([single]))
        let input = NativeBudgetCoverInput(plan: single, period: try fixture.september(single), destination: .init())
        #expect(throws: DomainValidationError.conflict) {
            try NativeBudgetCoverPreparation.prepare(
                input, source: .init(), amount: fixture.eur("1"), read: read, deviceID: fixture.device,
                at: fixture.instant, cutoff: fixture.today)
        }
    }
}
