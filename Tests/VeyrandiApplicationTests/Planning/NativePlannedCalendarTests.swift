import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePlannedCalendarTests {
    private let fixture: NativeSubscriptionPlanFixture
    private let end: FinancialDate

    init() throws {
        fixture = try NativeSubscriptionPlanFixture()
        end = try fixture.day(2028, 1, 31)
    }

    private func october() throws -> NativeStoryMonth { try .init(year: 2026, month: 10) }

    private func item(
        _ name: String, _ date: FinancialDate, _ amount: String?, currency: Currency = .eur
    ) throws -> NativePlannedItem {
        .init(
            source: .subscription(.init()), name: name, date: date,
            amount: try amount.map { try fixture.money($0, currency) }, isEstimate: false, status: nil)
    }

    @Test func weekFollowsTheWeekStartAndNeverMovesItsDays() throws {
        let today = fixture.today
        let monday = try NativeCalendarWeek(containing: today, firstWeekday: 2)
        let sunday = try NativeCalendarWeek(containing: today, firstWeekday: 1)
        #expect(monday.days.first == (try fixture.day(2026, 9, 21)))
        #expect(monday.days.last == (try fixture.day(2026, 9, 27)))
        #expect(sunday.days.first == (try fixture.day(2026, 9, 20)))
        #expect(sunday.days.last == (try fixture.day(2026, 9, 26)))
        #expect(monday.days.contains(today) && sunday.days.contains(today))
    }

    @Test func weekOnItsFirstDayStartsThere() throws {
        let sunday = try fixture.day(2026, 9, 27)
        #expect(try NativeCalendarWeek(containing: sunday, firstWeekday: 1).days.first == sunday)
        #expect(try NativeCalendarWeek(containing: sunday, firstWeekday: 2).days.last == sunday)
        let next = try NativeCalendarWeek(containing: sunday, firstWeekday: 2).moved(by: 1)
        #expect(next.days.first == (try fixture.day(2026, 9, 28)))
    }

    @Test func monthPlacesItsFirstDayByTheWeekStartAndKeepsItsDates() throws {
        let month = try NativeStoryMonth(year: 2026, month: 9)
        let items = [try item("Rent", try fixture.day(2026, 9, 2), "900")]
        let monday = try NativePlannedCalendar.month(month, items: items, firstWeekday: 2)
        let sunday = try NativePlannedCalendar.month(month, items: items, firstWeekday: 1)
        #expect(monday.leadingBlanks == 1)
        #expect(sunday.leadingBlanks == 2)
        #expect(monday.days == sunday.days)
        #expect(monday.days.count == 30)
        #expect(monday.days[1].items.map(\.name) == ["Rent"])
    }

    @Test func onlyAChargeBeforeTodayIsHandledAndEachSourceHasItsOwnID() throws {
        let today = fixture.today
        let yesterday = try today.adding(days: -1)
        let plan = EntityID<RepeatingPayment>()
        let owner = EntityID<Subscription>()
        let charge = NativePlannedItem(
            source: .subscription(owner), name: "Video", date: yesterday, amount: nil, isEstimate: false, status: nil)
        let payment = NativePlannedItem(
            source: .payment(plan: plan, slot: yesterday), name: "Rent", date: yesterday, amount: nil,
            isEstimate: false, status: .overdue)
        #expect(charge.isHandled(asOf: today))
        #expect(!charge.isHandled(asOf: yesterday))
        #expect(!payment.isHandled(asOf: today))
        #expect(charge.id == "subscription/\(owner.rawValue.uuidString)/2026-09-23")
        #expect(payment.id == "payment/\(plan.rawValue.uuidString)/2026-09-23")
        #expect(try NativePlannedDay(date: today, items: []).id == today)
    }

    @Test func dayTotalsStayExactAndNeverAddCurrencies() throws {
        let day = try fixture.day(2026, 10, 1)
        let groups = try NativePlannedCalendar.groups([
            try item("A", day, "0.10"), try item("B", day, "0.20"), try item("C", day, "5", currency: .usd),
            try item("D", try fixture.day(2026, 10, 3), "7"),
        ])
        #expect(groups.map(\.date) == [day, try fixture.day(2026, 10, 3)])
        #expect(groups[0].totals == [try fixture.money("0.30"), try fixture.money("5", .usd)])
        #expect(!groups[0].hasGap)
    }

    @Test func incomeHasItsOwnTotalAndNeverReducesThePayments() throws {
        let day = try fixture.day(2026, 10, 1)
        let salary = NativePlannedItem(
            source: .payment(plan: .init(), slot: day), name: "Salary", date: day, amount: try fixture.money("900"),
            isEstimate: false, status: .planned, isIncome: true)
        let group = try NativePlannedDay(date: day, items: [try item("A", day, "4"), salary])
        #expect(group.totals == [try fixture.money("4")])
        #expect(group.income == [try fixture.money("900")])
    }

    @Test func aChargeWithNoPriceIsAGapAndNotAZero() throws {
        let day = try fixture.day(2026, 10, 1)
        let groups = try NativePlannedCalendar.groups([try item("A", day, "4"), try item("Unpriced", day, nil)])
        #expect(groups[0].totals == [try fixture.money("4")])
        #expect(groups[0].hasGap)
    }

    @Test func subscriptionWithNoPriceStaysIdentifiable() throws {
        let plan = try fixture.plan(
            "Unpriced", .monthly(every: 1, day: 5), anchor: fixture.today, through: end,
            prices: [.init(first: fixture.today, last: end, amount: nil)])
        let window = try FinancialDateRange(start: october().first, end: october().last)
        let items = try NativePlannedCalendar.subscriptionItems(plans: [plan], window: window)
        #expect(items.map(\.name) == ["Unpriced"])
        #expect(items.first?.amount == nil)
        #expect(items.first?.source == .subscription(plan.subscription.id))
    }

    @Test func archivedSubscriptionPlansNothing() throws {
        let plan = try fixture.steady(
            "Old", .monthly(every: 1, day: 5), "9", through: end, state: .archived)
        let window = try FinancialDateRange(start: october().first, end: october().last)
        #expect(try NativePlannedCalendar.subscriptionItems(plans: [plan], window: window).isEmpty)
    }

    @Test func monthCostRanksByAmountThenChargeDayWithPercentsThatAddUp() throws {
        let plans = [
            try fixture.steady("Late", .monthly(every: 1, day: 22), "12.99", through: end),
            try fixture.steady("Internet", .monthly(every: 1, day: 2), "24.90", through: end),
            try fixture.steady("Early", .monthly(every: 1, day: 7), "12.99", through: end),
        ]
        let cost = try NativeSubscriptionMonthCost.make(plans: plans, month: october(), reportingCurrency: .eur)
        #expect(cost.total == (try fixture.money("50.88")))
        #expect(cost.isComplete)
        #expect(cost.rows.map(\.name) == ["Internet", "Early", "Late"])
        #expect(
            cost.rows.map(\.amount) == [
                try fixture.money("24.90"), try fixture.money("12.99"), try fixture.money("12.99"),
            ])
        #expect(
            cost.rows.map(\.date) == [
                try fixture.day(2026, 10, 2), try fixture.day(2026, 10, 7), try fixture.day(2026, 10, 22),
            ])
        #expect(cost.rows.compactMap(\.percent).reduce(0, +) == 100)
        #expect(cost.rows.map(\.percent) == [49, 26, 25])
    }

    @Test func monthCostKeepsAnotherCurrencyOutOfTheTotal() throws {
        let plans = [
            try fixture.steady("Local", .monthly(every: 1, day: 3), "10", through: end),
            try fixture.steady("Abroad", .monthly(every: 1, day: 4), "99", through: end, currency: .usd),
        ]
        let cost = try NativeSubscriptionMonthCost.make(plans: plans, month: october(), reportingCurrency: .eur)
        #expect(cost.total == (try fixture.money("10")))
        #expect(cost.rows.map(\.name) == ["Local"])
        #expect(cost.otherCurrency.map(\.name) == ["Abroad"])
        #expect(cost.otherCurrency.first?.amount == (try fixture.money("99", .usd)))
        #expect(cost.otherCurrency.first?.percent == nil)
    }

    @Test func monthCostOrdersEqualChargesByNameAndOtherCurrenciesByName() throws {
        let plans = [
            try fixture.steady("Beta", .monthly(every: 1, day: 3), "5", through: end),
            try fixture.steady("Alpha", .monthly(every: 1, day: 3), "5", through: end),
            try fixture.steady("Zulu", .monthly(every: 1, day: 4), "9", through: end, currency: .usd),
            try fixture.steady("Yankee", .monthly(every: 1, day: 4), "9", through: end, currency: .usd),
        ]
        let cost = try NativeSubscriptionMonthCost.make(plans: plans, month: october(), reportingCurrency: .eur)
        #expect(cost.rows.map(\.name) == ["Alpha", "Beta"])
        #expect(cost.rows.first?.id == plans[1].subscription.id)
        #expect(cost.otherCurrency.map(\.name) == ["Yankee", "Zulu"])
    }

    @Test func monthCostUsesTheCurrencyOfThePlanWhenNoneIsGiven() throws {
        let plan = try fixture.steady("Local", .monthly(every: 1, day: 3), "10", through: end)
        let cost = try NativeSubscriptionMonthCost.make(plans: [plan], month: october(), reportingCurrency: nil)
        #expect(cost.total == (try fixture.money("10")))
    }

    @Test func subscriptionThatChangesCurrencyInTheMonthHasNoOneAmount() throws {
        let plan = try fixture.plan(
            "Moved", .daily(every: 1), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: try fixture.day(2026, 10, 15), amount: "1", currency: .eur),
                .init(first: try fixture.day(2026, 10, 16), last: end, amount: "2", currency: .usd),
            ])
        let cost = try NativeSubscriptionMonthCost.make(plans: [plan], month: october(), reportingCurrency: .eur)
        #expect(cost.rows.isEmpty)
        #expect(cost.otherCurrency.isEmpty)
        #expect(cost.total == nil)
    }

    @Test func monthCostWithAGapIsNotComplete() throws {
        let plans = [
            try fixture.steady("Priced", .monthly(every: 1, day: 3), "10", through: end),
            try fixture.plan(
                "Unpriced", .monthly(every: 1, day: 5), anchor: fixture.today, through: end,
                prices: [.init(first: fixture.today, last: end, amount: nil)]),
            try fixture.plan(
                "Earlier", .monthly(every: 1, day: 2), anchor: fixture.today, through: end,
                prices: [.init(first: fixture.today, last: end, amount: nil)]),
        ]
        let cost = try NativeSubscriptionMonthCost.make(plans: plans, month: october(), reportingCurrency: .eur)
        #expect(!cost.isComplete)
        #expect(cost.gaps.map(\.name) == ["Earlier", "Unpriced"])
    }

    @Test func yearlyChargeCountsOnlyInItsMonth() throws {
        let plan = try fixture.steady(
            "Antivirus", .yearly(every: 1, month: 12, day: 3), "39.99", through: end)
        let october = try NativeSubscriptionMonthCost.make(plans: [plan], month: october(), reportingCurrency: .eur)
        let december = try NativeSubscriptionMonthCost.make(
            plans: [plan], month: try .init(year: 2026, month: 12), reportingCurrency: .eur)
        #expect(october.rows.isEmpty)
        #expect(october.total == nil)
        #expect(december.total == (try fixture.money("39.99")))
    }
}
