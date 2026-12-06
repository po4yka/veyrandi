import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetShownTimeTests {
    private let fixture: NativeBudgetPaceFixture

    init() throws { fixture = try NativeBudgetPaceFixture() }

    private func amount(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }

    private func lifeTime(_ first: String, then second: String, from change: FinancialDate) throws -> NativeLifeTime {
        let low = try PayDefinition(basis: .hourly(fixture.eur(first)), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(fixture.eur(second)), adjustments: PayAdjustments())
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                NativeJobTerms(starts: change, definition: high),
            ], createdAt: fixture.instant)
        return try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
    }

    private func row(
        limit: String, _ events: [LedgerEvent], in lifeTime: NativeLifeTime
    ) throws -> NativeBudgetBarShares {
        let plan = try fixture.plan(limit: limit)
        let read = try fixture.read(plan, events)
        return try #require(
            NativeBudgetBarShares.rows(read: read, today: fixture.day(9, 24), lifeTime: lifeTime)[plan.budget.id])
    }

    private func pace(limit: String, _ events: [LedgerEvent]) throws -> NativeBudgetPace {
        let plan = try fixture.plan(limit: limit)
        return try NativeBudgetPace.make(
            plan: plan, period: fixture.period(plan, 9), read: fixture.read(plan, events), today: fixture.day(9, 24))
    }

    @Test("Pay change inside a budget period: the row and its bar are in time")
    func rowInTime() throws {
        let time = try lifeTime("16", then: "20", from: fixture.day(9, 15))
        let events = [try fixture.expense("320", 9, 5), try fixture.expense("200", 9, 18)]
        let shares = try row(limit: "1200", events, in: time)
        let shown = try #require(shares.time)
        #expect(shown.limit == (try amount("60")))
        #expect(shown.spent == (try amount("30")))
        #expect(shown.left == (try amount("30")))
        #expect(shares.status == .within)
        #expect(shares.fill == 0.5)
        let paced = try #require(try pace(limit: "1200", events).shownTime(in: time, today: fixture.day(9, 24)))
        #expect([paced.limit, paced.spent, paced.left] == [shown.limit, shown.spent, shown.left])
    }

    @Test("Over state differs in time: the block shows money")
    func overStateDiffers() throws {
        let time = try lifeTime("10", then: "20", from: fixture.day(9, 24))
        let events = [try fixture.expense("1100", 9, 5)]
        let shares = try row(limit: "1200", events, in: time)
        #expect(shares.time == nil)
        #expect(shares.status == .within)
        #expect(shares.remaining?.money == (try fixture.eur("100")))
        let budgetPace = try pace(limit: "1200", events)
        #expect(budgetPace.time(in: time, today: try fixture.day(9, 24))?.left == (try amount("-50")))
        #expect(budgetPace.shownTime(in: time, today: try fixture.day(9, 24)) == nil)
    }

    @Test("An over state that is the same in both units keeps time")
    func overInBoth() throws {
        let time = try lifeTime("20", then: "20", from: fixture.day(9, 24))
        let shares = try row(limit: "400", [try fixture.expense("500", 9, 5)], in: time)
        #expect(shares.status == .over)
        #expect(shares.time?.left == (try amount("-5")))
    }

    @Test("Envelope rows calculate the amount left from time values")
    func envelopes() throws {
        let envelope = try NativeBudgetEnvelopeFixture()
        let plan = try envelope.plan()
        let read = try envelope.read(envelope.book([plan]))
        let rows = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: envelope.september(plan), read: read, cutoff: envelope.today)
        let time = try #require(
            NativeLifeTime(settings: .init(payPerHour: envelope.eur("20")), jobs: [], rates: nil))
        let times = NativeBudgetEnvelopeAnalysis.times(plan, rows: rows, at: (read, envelope.today, []), in: time)
        #expect(rows.map(\.isOver) == [false, true, false])
        #expect(times.count == 3)
        for row in rows {
            let remaining = ExactRational(try #require(row.remaining).amount)
            #expect(times[row.ruleID]?.left == (try remaining.divided(by: amount("20"))))
        }
    }

    @Test("A time that does not follow the state of money is not shown")
    func follows() throws {
        #expect(NativeLifeTime.follows(try amount("-2"), try amount("-1")) == (try amount("-2")))
        #expect(NativeLifeTime.follows(try amount("2"), try amount("-1")) == nil)
        #expect(NativeLifeTime.follows(.zero, try amount("1")) == nil)
        #expect(NativeLifeTime.follows(try amount("1"), nil) == nil)
    }
}
