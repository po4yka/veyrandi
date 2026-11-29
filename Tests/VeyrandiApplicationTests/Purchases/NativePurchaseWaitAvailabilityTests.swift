import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchaseWaitAvailabilityTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func wait(price: String = "100.00") throws -> NativePurchaseWait {
        try NativePurchaseWait(
            name: "Jacket", price: fixture.money(price), category: fixture.shopping.id, payee: "Store",
            startedAt: fixture.berlin(10, 1, 12, 0), tierDays: 7, timeZoneIdentifier: "Europe/Berlin")
    }

    @Test func aWaitReopensOnlyAfterASkipOrARemoval() throws {
        var open = try wait()
        #expect(!open.canReopen)
        try open.decide(.skipped, desire: nil, at: fixture.berlin(10, 2, 12, 0))
        #expect(open.canReopen)
        var bought = try wait()
        try bought.decide(.bought(event: EntityID<LedgerEvent>()), desire: nil, at: fixture.berlin(10, 2, 12, 0))
        #expect(!bought.canReopen)
    }

    @Test func payInPartsNeedsAValidCount() throws {
        let first = try fixture.day(11, 1)
        let valid = try #require(
            NativePayInParts.ifValid(count: 3, firstPayment: first, fees: nil, interest: nil, every: .week))
        #expect(valid == (try NativePayInParts(count: 3, firstPayment: first, fees: nil, interest: nil, every: .week)))
        #expect(NativePayInParts.ifValid(count: 1, firstPayment: first, fees: nil, interest: nil, every: .month) == nil)
    }

    @Test func waitTiersNeedValidRows() throws {
        let rows: [NativeWaitTiers.Row] = [.init(from: try ExactDecimal("50"), days: 2)]
        #expect(NativeWaitTiers.ifValid(rows: rows) == (try NativeWaitTiers(rows: rows)))
        #expect(NativeWaitTiers.ifValid(rows: [.init(from: .zero, days: 2)]) == nil)
    }

    @Test func aGoalSourceNeedsItsOwnTarget() throws {
        let entry = fixture.entry
        let (empty, _) = try fixture.book([])
        var read = try entry.read(empty)
        for name in ["Trip", "Car"] {
            var input = NativeGoalInput(spaceID: entry.space)
            input.name = name
            input.currency = .eur
            let prepared = try NativeGoalPreparation.prepare(
                input, amount: fixture.money("300"), read: read, deviceID: entry.device, at: entry.instant)
            read = try entry.read(read.ledger.applying(prepared.command, at: entry.instant).book)
        }
        let goals = read.ledger.planning.goals
        let targets = read.ledger.planning.targets
        let source = try #require(NativeGoalSource.ifValid(goal: goals[0], target: targets[0]))
        #expect(source == (try NativeGoalSource(goal: goals[0], target: targets[0])))
        let other = try #require(targets.first { $0.id != source.target.id })
        #expect(NativeGoalSource.ifValid(goal: goals[0], target: other) == nil)
    }

    @Test func waitDecisionsReadTheLedgerAndTheSkippedWaits() throws {
        let (book, events) = try fixture.book([
            .init(amount: "100.00", day: fixture.day(10, 10), category: fixture.shopping, payee: fixture.store)
        ])
        var skipped = try wait()
        let candidates = NativeWaitDecisions.candidatesIfAvailable(for: skipped, ledger: book, taken: [])
        #expect(candidates.map(\.event) == events)
        #expect(candidates == (try NativeWaitDecisions.candidates(for: skipped, ledger: book, taken: [])))
        try skipped.decide(.skipped, desire: nil, at: fixture.berlin(10, 2, 12, 0))
        #expect(NativeWaitDecisions.notSpentIfAvailable([skipped]) == [try fixture.money("100.00")])
        #expect(NativePurchaseReminders.movedIfAvailable([skipped], ledger: book).isEmpty)
    }

    @Test func commitmentsAnswerForAPriceAndACap() throws {
        let (book, _) = try fixture.book([
            .init(amount: "80.00", day: fixture.day(10, 12), category: fixture.shopping)
        ])
        let today = try fixture.day(10, 14)
        let now = try fixture.berlin(10, 14, 12, 0)
        let read = try fixture.entry.read(book)
        let rates = try NativeRatesToday(read: read, rates: [], today: today, reportingCurrency: .eur)
        let wait = try NativeSpendingCommitment(rule: .waitAtOrAbove(fixture.money("20.00"), days: 3))
        let line = try #require(
            NativeCommitments.waitDaysIfAvailable(
                for: fixture.money("22.00"), commitments: [wait], tiers: .standard, rates: rates, at: now))
        #expect(line == .value(3))
        let cap = NativeSpendingCommitment(
            rule: .cap(category: fixture.shopping.id, period: .weekly, limit: try fixture.money("100.00")))
        let status = try #require(
            NativeCommitments.capStatusIfAvailable(cap, at: now, read: read, rates: [], today: today))
        #expect(status.left == (try fixture.money("20.00")))
        #expect(NativeCommitments.capStatusIfAvailable(wait, at: now, read: read, rates: [], today: today) == nil)
        let rate = try fixture.rate(.usd, .eur, "0.92", on: today)
        #expect(
            NativeCommitments.capStatusIfAvailable(cap, at: now, read: read, rates: [rate, rate], today: today)
                == nil)
    }
}
