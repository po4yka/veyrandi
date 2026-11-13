import Testing
@testable import VeyrandiApplication
import VeyrandiCore

/// The Data scope domains read from one accepted read: only complete exact amounts, in a stable order, with at most
/// 20 items. Expected values come from the amounts of each test. Budget fixture: limit EUR 400.00, period September
/// 2026, cutoff 24 September 2026. Subscription fixture: today 24 September 2026.
@Suite("Ask AI data scope domains")
struct NativeConversationDomainSourceTests {
    @Test("A budget sends the limit and the spending of its current period; a trashed budget sends nothing")
    func budgetsSendTheCurrentPeriod() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(
            plan, [fixture.expense("450", 9, 2), fixture.expense("30", 9, 12)],
            others: [fixture.inactivePlan(limit: "100")])
        let cutoff = try fixture.day(9, 24)
        let budgets = NativeConversationDomainSource.budgets(read: read, cutoff: cutoff)
        let budget = try #require(budgets.first)
        #expect(budgets.count == 1)
        #expect(budget.id == "b1")
        #expect(budget.name == "Food")
        #expect(budget.budget == .init(spaceID: fixture.space, id: plan.budget.id))
        #expect(budget.period == (try fixture.period(plan, 9)).definition.dates)
        #expect(budget.limit == (try fixture.eur("400.00")))
        #expect(budget.spent == (try fixture.eur("480.00")))
        #expect(NativeConversationDomain.budgets.count(read: read, cutoff: cutoff) == 1)
    }

    @Test("A budget with a dollar record and no rate is incomplete and is left out")
    func incompleteBudgetIsLeftOut() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [fixture.expense("20", 9, 3), fixture.dollarExpense("10", 9, 4)])
        #expect(NativeConversationDomainSource.budgets(read: read, cutoff: try fixture.day(9, 24)).isEmpty)
    }

    @Test("After the horizon a budget sends its last period, with only that period's spending")
    func budgetAfterItsHorizonSendsTheLastPeriod() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [fixture.expense("20", 9, 3), fixture.expense("25", 10, 5)])
        let afterHorizon = try FinancialDate(year: 2026, month: 12, day: 2)
        let budget = try #require(NativeConversationDomainSource.budgets(read: read, cutoff: afterHorizon).first)
        #expect(budget.period == (try fixture.period(plan, 10)).definition.dates)
        #expect(budget.spent == (try fixture.eur("25.00")))
    }

    @Test("Each active subscription sends its next charge, in date order; an archived one sends nothing")
    func subscriptionsSendTheNextCharge() throws {
        let fixture = try NativeSubscriptionPlanFixture()
        let end = try fixture.day(2027, 12, 31)
        let book = try LedgerBook(
            spaceID: fixture.space,
            planning: .init(subscriptions: [
                fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
                fixture.steady("Cloud storage", .monthly(every: 1, day: 25), "2.99", through: end),
                fixture.steady("Old magazine", .monthly(every: 1, day: 26), "4.00", through: end, state: .archived),
            ]))
        let read = try fixture.read(book)
        let charges = NativeConversationDomainSource.subscriptions(read: read, cutoff: fixture.today)
        #expect(charges.map(\.id) == ["s1", "s2"])
        #expect(charges.map(\.name) == ["Cloud storage", "Music streaming"])
        #expect(charges.map(\.date) == (try [fixture.day(2026, 9, 25), fixture.day(2026, 9, 28)]))
        #expect(charges.map(\.amount) == (try [fixture.money("2.99"), fixture.money("9.99")]))
        #expect(NativeConversationDomain.subscriptions.count(read: read, cutoff: fixture.today) == 2)
    }

    @Test("At most 20 subscriptions are sent")
    func subscriptionsStopAtTheLimit() throws {
        let fixture = try NativeSubscriptionPlanFixture()
        let end = try fixture.day(2027, 12, 31)
        let plans = try (1...21).map { index in
            try fixture.steady("Plan \(index)", .monthly(every: 1, day: 28), "1.00", through: end)
        }
        let read = try fixture.read(LedgerBook(spaceID: fixture.space, planning: .init(subscriptions: plans)))
        let charges = NativeConversationDomainSource.subscriptions(read: read, cutoff: fixture.today)
        #expect(charges.count == NativeConversationDomainSource.limit)
        #expect(charges.last?.id == "s20")
    }

    @Test("A book without plans sends no budgets, charges, or planned payments")
    func emptyBookSendsNothing() throws {
        let fixture = try NativeSubscriptionPlanFixture()
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        for domain in NativeConversationDomain.allCases {
            #expect(domain.count(read: read, cutoff: fixture.today) == 0)
        }
    }
}
