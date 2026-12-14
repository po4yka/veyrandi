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

    private func pace(
        limit: String, _ events: [LedgerEvent], month: Int = 9, today: FinancialDate? = nil
    ) throws -> NativeBudgetPace {
        let plan = try fixture.plan(limit: limit)
        return try NativeBudgetPace.make(
            plan: plan, period: fixture.period(plan, month), read: fixture.read(plan, events),
            today: today ?? fixture.day(9, 24))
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
        #expect(budgetPace.evenTime(in: time, today: try fixture.day(9, 24)) == nil)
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

    @Test("Ahead of even pace is the time spent less the time of even pace")
    func evenPace() throws {
        let today = try fixture.day(9, 15)
        let paced = try pace(limit: "1200", [try fixture.expense("700", 9, 5)], today: today)
        guard case .ahead = paced.even?.status else {
            Issue.record("The budget is not ahead of even pace in money")
            return
        }
        let raised = try lifeTime("25", then: "20", from: fixture.day(9, 10))
        #expect(paced.evenTime(in: raised, today: today) == nil)
        let flat = try lifeTime("20", then: "20", from: fixture.day(9, 10))
        let even = try #require(paced.evenTime(in: flat, today: today))
        #expect(even.even == (try amount("30")))
        #expect(even.ahead == (try amount("5")))
        let behind = try pace(limit: "1200", [try fixture.expense("100", 9, 5)], today: today)
        let calm = try #require(behind.evenTime(in: flat, today: today))
        #expect(calm.even == (try amount("30")))
        #expect(calm.ahead == nil)
    }

    @Test("A budget on pace in money and ahead in time shows the even pace in money")
    func onPaceDiffers() throws {
        let today = try fixture.day(9, 15)
        let paced = try pace(limit: "1200", [try fixture.expense("500", 9, 5)], today: today)
        #expect(paced.even?.status == .onPace)
        let time = try lifeTime("10", then: "20", from: fixture.day(9, 10))
        let raw = try #require(paced.time(in: time, today: today))
        #expect([raw.limit, raw.spent] == [try amount("60"), try amount("50")])
        #expect(paced.shownTime(in: time, today: today) == nil)
        #expect(paced.evenTime(in: time, today: today) == nil)
    }

    @Test("The time ahead of the even pace after a pay change is worked out at the pay of each day")
    func evenPaceAfterPayChange() throws {
        let today = try fixture.day(9, 15)
        let paced = try pace(limit: "1200", [try fixture.expense("700", 9, 5)], today: today)
        let time = try lifeTime("15", then: "20", from: fixture.day(9, 10))
        let even = try #require(paced.evenTime(in: time, today: today))
        #expect(even.even == (try amount("30")))
        #expect(even.ahead == (try amount("50").divided(by: amount("3"))))
        #expect(paced.shownTime(in: time, today: today)?.spent == (try amount("140").divided(by: amount("3"))))
    }

    @Test("A budget period whose net spending has another sign in time shows money")
    func periodSpent() throws {
        let plan = try fixture.plan(limit: "1200")
        let read = try fixture.read(
            plan, [try fixture.expense("100", 9, 5), try fixture.expense("110", 9, 20, purpose: .refund)])
        let today = try fixture.day(9, 24)
        let results = try #require(try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today).calculation.value)
        let time = try lifeTime("10", then: "20", from: fixture.day(9, 10))
        let periods = NativeBudgetTime.periods(
            in: time, plan: plan, calculations: results, at: (read, today, []))
        let september = try fixture.period(plan, 9)
        let result = try #require(results.first { $0.period == september.id })
        let shown = try #require(periods[september.id])
        #expect(shown.spent == (try amount("4.5")))
        #expect(!result.spending.value.isPositive)
        #expect(NativeLifeTime.follows(shown.spent, result.spending.value) == nil)
        let flat = try lifeTime("20", then: "20", from: fixture.day(9, 10))
        let agreeing = try #require(
            NativeBudgetTime.periods(in: flat, plan: plan, calculations: results, at: (read, today, []))[
                september.id])
        #expect(NativeLifeTime.follows(agreeing.spent, result.spending.value) != nil)
    }

    @Test("A selected day with nothing left in money and time left shows money")
    func zeroLeftDay() throws {
        let time = try lifeTime("10", then: "40", from: fixture.day(9, 10))
        let today = try fixture.day(9, 24)
        let paced = try pace(limit: "1200", [try fixture.expense("1200", 9, 5), try fixture.expense("100", 9, 20)])
        #expect(paced.shownTime(in: time, today: today)?.left == (try amount("-92.5")))
        let first = try #require(paced.days.first { $0.day == (try? fixture.day(9, 5)) })
        #expect(paced.margin(after: first)?.money.isZero == true)
        let index = try #require(paced.days.firstIndex(of: first))
        #expect(paced.shownTime(in: time, today: today)?.left(after: index) == (try amount("-90")))
        #expect(paced.shownTime(in: time, today: today, after: first) == nil)
    }

    @Test("A selected day whose state differs in time shows money")
    func selectedDay() throws {
        let time = try lifeTime("40", then: "10", from: fixture.day(9, 10))
        let today = try fixture.day(9, 24)
        let paced = try pace(limit: "1200", [try fixture.expense("1300", 9, 5), try fixture.expense("900", 9, 20)])
        #expect(paced.shownTime(in: time, today: today)?.left == (try amount("-2.5")))
        let first = try #require(paced.days.first { $0.day == (try? fixture.day(9, 5)) })
        #expect(first.isOver)
        #expect(paced.shownTime(in: time, today: today, after: first) == nil)
        let last = try #require(paced.days.first { $0.day == (try? fixture.day(9, 20)) })
        let shown = try #require(paced.shownTime(in: time, today: today, after: last))
        let expected = [try amount("90"), try amount("122.5"), try amount("-2.5")]
        #expect([shown.spending, shown.spent, shown.left] == expected)
    }

    @Test("A future period values its limit at the pay of the current day")
    func futurePeriod() throws {
        let time = try lifeTime("20", then: "40", from: fixture.day(10, 15))
        let today = try fixture.day(9, 24)
        let october = try pace(limit: "1200", [], month: 10, today: today)
        #expect(october.today == nil)
        #expect(october.shownTime(in: time, today: today)?.limit == (try amount("60")))
    }

    @Test("An envelope values a linked refund at the pay of its purchase date")
    func envelopeRefund() throws {
        let envelope = try NativeBudgetEnvelopeFixture()
        let plan = try envelope.plan()
        let purchase = try envelope.event("100", envelope.eatingOut, 9, 5)
        let book = try envelope.book([plan], events: [purchase])
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: envelope.eur("40"), on: envelope.day(9, 20), read: envelope.read(book),
            stamp: (envelope.device, envelope.instant))
        let read = try envelope.read(book.applying(command, at: envelope.instant).book)
        let rows = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: envelope.september(plan), read: read, cutoff: envelope.today)
        let time = try lifeTime("16", then: "20", from: fixture.day(9, 15))
        let times = NativeBudgetEnvelopeAnalysis.times(plan, rows: rows, at: (read, envelope.today, []), in: time)
        let eating = try #require(times[try envelope.rule(plan, envelope.eatingOut).id])
        #expect(eating.limit == (try amount("6")))
        #expect(eating.spent == (try amount("3.75")))
        #expect(eating.left == (try amount("2.25")))
    }

    @Test("A time that does not follow the state of money is not shown")
    func follows() throws {
        #expect(NativeLifeTime.follows(try amount("-2"), try amount("-1")) == (try amount("-2")))
        #expect(NativeLifeTime.follows(try amount("2"), try amount("-1")) == nil)
        #expect(NativeLifeTime.follows(.zero, try amount("1")) == nil)
        #expect(NativeLifeTime.follows(try amount("1"), nil) == nil)
    }
}
