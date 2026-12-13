import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetPaceTests {
    @Test func underTheLimitTheStepLineRisesOnTheDayOfEachSpendAndHoldsThroughToday() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2), try fixture.expense("18.50", 9, 3)])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 9), read: read, today: try fixture.day(9, 24))
        #expect(pace.state == .ready)
        #expect(pace.days.count == 24)
        #expect(pace.days.first?.day == (try fixture.day(9, 1)))
        #expect(pace.days.last?.day == (try fixture.day(9, 24)))
        #expect(pace.today == (try fixture.day(9, 24)))
        let cumulative = try pace.days.prefix(4).map { try fixture.money($0.cumulative) }
        #expect(cumulative == (try ["0.00", "48.30", "66.80", "66.80"].map(fixture.eur)))
        #expect(try fixture.money(try #require(pace.days.last).cumulative) == (try fixture.eur("66.80")))
        #expect(try fixture.money(pace.days[1].spending) == (try fixture.eur("48.30")))
        #expect(try fixture.money(pace.days[2].spending) == (try fixture.eur("18.50")))
        #expect(pace.limit?.money == (try fixture.eur("400.00")))
        #expect(pace.spent?.money == (try fixture.eur("66.80")))
        #expect(pace.remaining?.money == (try fixture.eur("333.20")))
        #expect(pace.overBy == nil)
        #expect(!pace.isOver)
        #expect(pace.overRuns.isEmpty)
        #expect(abs(try #require(pace.days.last).plotted - 66.8) < 1e-9)
        #expect(abs(try #require(pace.limit).plotted - 400) < 1e-9)
        #expect(pace.yDomain.lowerBound == 0)
        #expect(pace.yDomain.upperBound > 400)
    }

    @Test func overTheLimitThePartAboveItStartsOnTheDayTheTotalCrossesIt() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("300.00", 9, 2), try fixture.expense("207.72", 9, 10)])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 9), read: read, today: try fixture.day(9, 24))
        #expect(pace.isOver)
        #expect(pace.spent?.money == (try fixture.eur("507.72")))
        #expect(pace.overBy?.money == (try fixture.eur("107.72")))
        #expect(pace.remaining?.money == (try fixture.eur("-107.72")))
        #expect(pace.days.filter(\.isOver).count == 15)
        let run = try #require(pace.overRuns.first)
        #expect(pace.overRuns.count == 1)
        #expect(
            run.map(\.day) == [try fixture.day(9, 10), try fixture.day(9, 10), try fixture.day(9, 24)])
        #expect(abs(run[0].value - 400) < 1e-9)
        #expect(abs(run[1].value - 507.72) < 1e-9)
        #expect(abs(run[2].value - 507.72) < 1e-9)
        #expect(pace.yDomain.upperBound > 507.72)
    }

    @Test func aRefundBringsTheLineBackUnderTheLimitAndTheOverPartEndsAtTheLimit() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(
            plan,
            [
                try fixture.expense("450", 9, 2), try fixture.expense("100", 9, 10, purpose: .refund),
            ])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 9), read: read, today: try fixture.day(9, 24))
        #expect(!pace.isOver)
        #expect(pace.spent?.money == (try fixture.eur("350.00")))
        let run = try #require(pace.overRuns.first)
        #expect(pace.overRuns.count == 1)
        #expect(
            run.map(\.day) == [
                try fixture.day(9, 2), try fixture.day(9, 2), try fixture.day(9, 10), try fixture.day(9, 10),
            ])
        #expect(run.map(\.value) == [400, 450, 450, 400])
    }

    @Test func exactConversionMarksOnlyTheSelectedSpendingAndItsBalance() throws {
        let fixture = try NativeBudgetPaceFixture()
        let today = try fixture.day(9, 24)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Manual", date: today, observedAt: fixture.instant, manualOverride: true))
        let events = [try fixture.dollarExpense("10", 9, 5), try fixture.expense("2", 9, 2)]
        func pace(_ plan: BudgetPlan) throws -> NativeBudgetPace {
            try NativeBudgetPace.make(
                plan: plan, period: fixture.period(plan, 9), read: fixture.read(plan, events), today: today,
                rates: [rate])
        }
        let mixed = try pace(fixture.plan(limit: "100"))
        #expect(mixed.remaining?.money == (try fixture.eur("89")))
        #expect(mixed.remaining?.isEstimated == true)
        #expect(mixed.spent?.isEstimated == true)
        #expect(mixed.limit?.isEstimated == false)
        let earlier = try #require(mixed.days.first { $0.day.day == 2 })
        let later = try #require(mixed.days.first { $0.day.day == 5 })
        #expect(!earlier.cumulativeFigure.isEstimated)
        #expect(earlier.spendingFigure?.isEstimated == false)
        #expect(later.spendingFigure?.isEstimated == true)
        #expect(mixed.days.last?.spendingFigure?.isEstimated == false)
        #expect(mixed.margin(after: earlier)?.isEstimated == false)
        #expect(later.cumulativeFigure.isEstimated)
        #expect(mixed.margin(after: later)?.isEstimated == true)

        let local = try pace(fixture.plan(limit: "100", rules: [.init(accounts: [fixture.accountReference])]))
        #expect(local.remaining?.money == (try fixture.eur("98")))
        #expect(local.remaining?.isEstimated == false)
        #expect(local.spent?.isEstimated == false)

        let zero = try fixture.plan(limit: "0")
        let over = try pace(zero)
        #expect(over.overBy?.money == (try fixture.eur("11")))
        #expect(over.overBy?.isEstimated == true)
        let rows = NativeBudgetBarShares.rows(read: try fixture.read(zero, events), today: today, rates: [rate])
        #expect(rows[zero.budget.id]?.overBy == over.overBy)
    }

    @Test func onlyAnActualConvertedCarryChangesTheNextLimit() throws {
        let fixture = try NativeBudgetPaceFixture()
        let today = try fixture.day(10, 5)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Manual", date: today, observedAt: fixture.instant, manualOverride: true))
        for capped in [false, true] {
            let cap = try capped ? fixture.eur("20") : nil
            let plan = try fixture.plan(limit: "100", rollover: BudgetRollover(mode: .positiveOnly, cap: cap))
            let read = try fixture.read(plan, [fixture.dollarExpense("10", 9, 5)])
            let pace = try NativeBudgetPace.make(
                plan: plan, period: fixture.period(plan, 10), read: read, today: today, rates: [rate])
            #expect(pace.remaining?.money == (try fixture.eur(capped ? "120" : "191")))
            #expect(pace.limit?.isEstimated == !capped)
            #expect(pace.remaining?.isEstimated == !capped)
            #expect(pace.spent?.isEstimated == false)
        }
    }

    @Test func aPastPeriodCoversTheWholePeriodAndHasNoTodayMarker() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2), try fixture.expense("20", 10, 3)])
        let september = try fixture.period(plan, 9)
        let pace = try NativeBudgetPace.make(plan: plan, period: september, read: read, today: try fixture.day(10, 5))
        #expect(pace.today == nil)
        #expect(pace.days.count == 30)
        #expect(pace.days.last?.day == (try fixture.day(9, 30)))
        #expect(pace.spent?.money == (try fixture.eur("48.30")))
        #expect(pace.remaining?.money == (try fixture.eur("351.70")))
        #expect(
            try NativeBudgetPace.currentPeriod(in: plan, today: try fixture.day(10, 5))?.id
                == fixture.period(plan, 10).id)
    }

    @Test func aPeriodThatHasNotStartedHasNoRowsAndNothingSpent() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 10), read: read, today: try fixture.day(9, 24))
        #expect(pace.state == .ready)
        #expect(pace.days.isEmpty)
        #expect(pace.today == nil)
        #expect(pace.spent?.money == (try fixture.eur("0.00")))
        #expect(pace.remaining?.money == (try fixture.eur("400.00")))
    }

    @Test func incompleteInputsGiveTheStateAndNoRows() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: nil)
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2)])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 9), read: read, today: try fixture.day(9, 24))
        #expect(pace.state == .incomplete)
        #expect(pace.days.isEmpty)
        #expect(pace.limit == nil)
        #expect(pace.spent == nil)
        #expect(pace.overRuns.isEmpty)
    }

    @Test func aCashAssignmentBudgetHasNoPaceChart() throws {
        let fixture = try NativeBudgetPaceFixture()
        let cash = try fixture.cashPlan()
        let read = try fixture.read(try fixture.plan(limit: "400"), [])
        #expect(throws: DomainValidationError.self) {
            try NativeBudgetPace.make(
                plan: cash, period: try #require(cash.periods.first), read: read, today: try fixture.day(9, 24))
        }
    }

    @Test func theCurrentPeriodIsTheOneWithTodayOtherwiseTheNearestEnd() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let september = try fixture.period(plan, 9)
        let october = try fixture.period(plan, 10)
        #expect(NativeBudgetPace.currentPeriod(in: plan, today: try fixture.day(9, 24))?.id == september.id)
        #expect(NativeBudgetPace.currentPeriod(in: plan, today: try fixture.day(10, 1))?.id == october.id)
        #expect(NativeBudgetPace.currentPeriod(in: plan, today: try fixture.day(8, 20))?.id == september.id)
        #expect(NativeBudgetPace.currentPeriod(in: plan, today: try fixture.day(12, 1))?.id == october.id)
    }
}

struct NativeBudgetBarTests {
    @Test func withinTheLimitTheFillIsTheSpentShareAndThereIsNoOverflow() throws {
        let fixture = try NativeBudgetPaceFixture()
        let bar = try fixture.bar(limit: "250", expenses: ["243.10"])
        #expect(bar.status == .within)
        #expect(abs(bar.fill - 0.9724) < 1e-9)
        #expect(bar.overflow == 0)
        #expect(bar.limitShare == 1)
        #expect(bar.spent?.money == (try fixture.eur("243.10")))
        #expect(bar.remaining?.money == (try fixture.eur("6.90")))
        #expect(bar.overBy == nil)
    }

    @Test func overTheLimitTheFillReachesTheLimitAndTheOverflowIsAShareOfTheLimit() throws {
        let fixture = try NativeBudgetPaceFixture()
        let bar = try fixture.bar(limit: "120", expenses: ["168.40"])
        #expect(bar.status == .over)
        #expect(bar.fill == 1)
        #expect(abs(bar.overflow - 0.403333) < 1e-9)
        #expect(abs(bar.overflow - 0.4033) < 1e-4)
        #expect(abs(bar.limitShare - 120.0 / 168.4) < 1e-5)
        #expect(bar.overBy?.money == (try fixture.eur("48.40")))
        #expect(bar.remaining == nil)
    }

    @Test func spendingAgainstAZeroLimitIsAllOverflow() throws {
        let fixture = try NativeBudgetPaceFixture()
        let bar = try fixture.bar(limit: "0", expenses: ["10"])
        #expect(bar.status == .over)
        #expect(bar.fill == 0)
        #expect(bar.overflow == .infinity)
        #expect(bar.limitShare == 0)
        #expect(bar.overBy?.money == (try fixture.eur("10.00")))
    }

    @Test func nothingSpentFillsNothingAndAnExactLimitFillsTheTrack() throws {
        let fixture = try NativeBudgetPaceFixture()
        let empty = try fixture.bar(limit: "250", expenses: [])
        #expect(empty.status == .within)
        #expect(empty.fill == 0)
        #expect(empty.remaining?.money == (try fixture.eur("250.00")))
        let exact = try fixture.bar(limit: "250", expenses: ["250"])
        #expect(exact.status == .within)
        #expect(exact.fill == 1)
        #expect(exact.remaining?.money == (try fixture.eur("0.00")))
    }

    @Test func aMissingLimitOrCalculationHasItsOwnState() throws {
        let fixture = try NativeBudgetPaceFixture()
        let noLimit = try fixture.bar(limit: nil, expenses: ["10"])
        #expect(noLimit.status == .incomplete)
        #expect(noLimit.spent == nil)
        let plan = try fixture.plan(limit: "250")
        let missing = NativeBudgetBarShares.make(
            plan: plan, calculation: nil,
            catalog: try fixture.read(
                plan,
                []
            ).ledger.catalog)
        #expect(missing.status == .unavailable)
        #expect(missing.overBy == nil)
    }

    @Test func rowsReadTheCurrentPeriodOfEachExpenseLimitBudgetOnce() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "250")
        let read = try fixture.read(plan, [try fixture.expense("243.10", 9, 5), try fixture.expense("90", 10, 2)])
        let rows = NativeBudgetBarShares.rows(read: read, today: try fixture.day(9, 24))
        #expect(rows.count == 1)
        #expect(rows[plan.budget.id]?.status == .within)
        #expect(rows[plan.budget.id]?.spent?.money == (try fixture.eur("243.10")))
    }

    @Test func aBudgetThatSelectsOneCategoryCarriesItAndAnyOtherSelectionCarriesNone() throws {
        let fixture = try NativeBudgetPaceFixture()
        let groceries = try fixture.category("Groceries")
        let travel = try fixture.category("Travel")
        let one = try fixture.plan(limit: "250", rules: [.init(categories: [groceries.reference])])
        #expect(try fixture.bar(plan: one, categories: [groceries]).category == groceries.reference)
        let sameTwice = try fixture.plan(
            limit: "250",
            rules: [.init(categories: [groceries.reference]), .init(categories: [groceries.reference])])
        #expect(try fixture.bar(plan: sameTwice, categories: [groceries]).category == groceries.reference)
        let excluding = try fixture.plan(
            limit: "250",
            rules: [.init(categories: [groceries.reference]), .init(categories: [travel.reference], excluded: true)])
        #expect(try fixture.bar(plan: excluding, categories: [groceries, travel]).category == groceries.reference)
        let two = try fixture.plan(limit: "250", rules: [.init(categories: [groceries.reference, travel.reference])])
        #expect(try fixture.bar(plan: two, categories: [groceries, travel]).category == nil)
        let account = try fixture.plan(
            limit: "250",
            rules: [.init(categories: [groceries.reference]), .init(accounts: [fixture.accountReference])])
        #expect(try fixture.bar(plan: account, categories: [groceries]).category == nil)
        let none = try fixture.plan(limit: "250")
        #expect(try fixture.bar(plan: none, categories: []).category == nil)
    }
}
