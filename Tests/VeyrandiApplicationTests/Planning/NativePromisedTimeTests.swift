import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePromisedTimeTests {
    private let fixture: NativeBudgetPaceFixture
    private let today: FinancialDate
    private let lifeTime: NativeLifeTime

    init() throws {
        fixture = try NativeBudgetPaceFixture()
        today = try fixture.day(9, 10)
        lifeTime = try #require(
            NativeLifeTime(settings: .init(payPerHour: fixture.eur("10")), jobs: [], rates: nil))
    }

    private func payment(
        _ name: String, _ amount: String, currency: Currency = .eur, schedule: RecurrenceSchedule,
        lastDay: FinancialDate? = nil, direction: ObligationDirection = .payable, isEstimate: Bool = false,
        changes: [(slot: FinancialDate, due: FinancialDate?, amount: String?)] = []
    ) throws -> RepeatingPaymentPlan {
        let start = try fixture.day(9, 1)
        let terms = try RecurrenceTerms(
            metadata: fixture.metadata, effective: .init(start: start, end: lastDay ?? start.adding(days: 1500)),
            settings: .init(schedule: schedule, clock: .init(timeZoneIdentifier: "UTC")))
        let rule = try RecurrenceRule(
            metadata: fixture.metadata, name: name, terms: [.init(spaceID: fixture.space, id: terms.id)])
        let unit = currency == .usd ? fixture.dollarUnit : fixture.unit
        return try RepeatingPaymentPlan(
            payment: .init(
                metadata: fixture.metadata, direction: direction, rule: .init(spaceID: fixture.space, id: rule.id),
                lastDay: lastDay),
            rule: rule,
            terms: [
                .init(
                    recurrence: .init(terms: terms, anchor: start),
                    amount: Money(amount, currency: currency),
                    isEstimate: isEstimate, account: .init(spaceID: fixture.space, id: unit.id), category: nil,
                    note: nil)
            ],
            overrides: changes.map { change in
                .init(
                    key: .init(
                        rule: .init(spaceID: fixture.space, id: rule.id),
                        terms: .init(spaceID: fixture.space, id: terms.id), slot: change.slot),
                    dueDate: change.due, skipped: change.due == nil && change.amount == nil,
                    amount: try change.amount.map { try Money($0, currency: currency) })
            })
    }

    private func time(
        _ payments: [RepeatingPaymentPlan], subscriptions: [SubscriptionPlan] = []
    ) throws -> NativePromisedTime {
        try .make(in: book(payments, subscriptions), today: today, lifeTime: lifeTime)
    }

    private func book(
        _ payments: [RepeatingPaymentPlan], _ subscriptions: [SubscriptionPlan]
    ) throws -> LedgerBook {
        try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account, fixture.dollarAccount],
            units: [fixture.unit, fixture.dollarUnit],
            planning: .init(subscriptions: subscriptions, repeatingPayments: payments))
    }

    private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }

    @Test func eachPromiseHoldsTheHoursOfEachOfTheNextTwelveMonths() throws {
        let loanEnd = try fixture.day(12, 31)
        let time = try time([
            payment("Insurance", "240", schedule: .yearly(every: 1, month: 3, day: 1)),
            payment("Rent", "800", schedule: .monthly(every: 1, day: 5)),
            payment("Loan", "160", schedule: .monthly(every: 1, day: 5), lastDay: loanEnd),
        ])
        #expect(time.months.first == (try fixture.day(10, 1)))
        #expect(time.months.count == 12)
        #expect(time.promises.map(\.name) == ["Rent", "Loan", "Insurance"])
        let rent = time.promises[0], loan = time.promises[1], insurance = time.promises[2]
        #expect(rent.months == Array(repeating: try hours("80"), count: 12))
        #expect(rent.end == nil && rent.onlyDate == nil)
        #expect(loan.months.map { Array($0.prefix(4)) } == [try hours("16"), try hours("16"), try hours("16"), .zero])
        #expect(loan.end == .last(loanEnd))
        #expect(insurance.onlyDate == (try FinancialDate(year: 2027, month: 3, day: 1)))
        #expect(insurance.months?[5] == (try hours("24")))
        #expect(time.hours() == (try hours("1032")))
        #expect(time.load()?[5] == (try hours("104")))
        #expect(time.load()?[0] == (try hours("96")))
    }

    @Test func aReleasedPromiseLeavesTheTotalAndEachMonth() throws {
        let time = try time([
            payment("Rent", "800", schedule: .monthly(every: 1, day: 5)),
            payment("Gym", "40", schedule: .monthly(every: 1, day: 9)),
        ])
        #expect(time.hours(without: [time.promises[1].id]) == (try hours("960")))
        #expect(time.load(without: [time.promises[0].id]) == Array(repeating: try hours("4"), count: 12))
        #expect(time.hours(without: Set(time.promises.map(\.id))) == .zero)
    }

    @Test func aSubscriptionIsAPromiseUntilItsEnd() throws {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let last = try fixture.day(12, 31)
        let end = try FinancialDate(year: 2030, month: 1, day: 1)
        let time = try time(
            [],
            subscriptions: [
                plans.steady("Music", .monthly(every: 1, day: 5), "10", through: end),
                plans.steady("Video", .monthly(every: 1, day: 5), "20", through: last),
                plans.steady("Free", .monthly(every: 1, day: 5), "0", through: end),
                plans.steady("Old", .monthly(every: 1, day: 5), "9", through: end, state: .archived),
            ])
        #expect(time.promises.map(\.name) == ["Music", "Video"])
        #expect(time.promises[0].end == nil)
        #expect(time.promises[0].hours == (try hours("12")))
        #expect(time.promises[1].end == .planned(last))
        #expect(time.promises[1].hours == (try hours("6")))
    }

    @Test func onlyACancelledSubscriptionHasALastDay() throws {
        let last = try fixture.day(12, 31)
        let end = try FinancialDate(year: 2030, month: 1, day: 1)
        let plan = try NativeSubscriptionPlanFixture(space: fixture.space).steady(
            "Video", .monthly(every: 1, day: 5), "20", through: last)
        let subscription = try Subscription(
            id: plan.subscription.id, metadata: plan.subscription.metadata, name: plan.subscription.name,
            recurrence: plan.subscription.recurrence,
            profile: .init(cancellation: .init(day: last, previousEnd: end, reversible: true)))
        let cancelled = try SubscriptionPlan(
            subscription: subscription, rule: plan.rule, recurrences: plan.recurrences, terms: plan.terms, access: [],
            reportingCurrency: .eur, horizon: plan.horizon)
        #expect(try time([], subscriptions: [plan]).promises.map(\.end) == [.planned(last)])
        #expect(try time([], subscriptions: [cancelled]).promises.map(\.end) == [.last(last)])
    }

    @Test func aPromiseThatEndsOnTheLastDayOfTheWindowStatesThatDay() throws {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let last = try FinancialDate(year: 2027, month: 9, day: 30)
        let time = try time(
            [payment("Loan", "40", schedule: .monthly(every: 1, day: 5), lastDay: last)],
            subscriptions: [plans.steady("Music", .monthly(every: 1, day: 5), "10", through: last)])
        #expect(time.promises.map(\.end) == [.last(last), .planned(last)])
    }

    @Test func promisesWithOneNameAndTimeKeepOneOrder() throws {
        let payments = try (0..<6).map { _ in try payment("Gym", "40", schedule: .monthly(every: 1, day: 9)) }
        let order = payments.map(\.payment.id.rawValue.uuidString).sorted()
        #expect(try time(payments).promises.map(\.id.uuid.uuidString) == order)
        #expect(try time(payments.reversed()).promises.map(\.id.uuid.uuidString) == order)
    }

    @Test func aSkippedChangedOrPostponedPaymentChangesOnlyItsMonth() throws {
        let november = try fixture.day(11, 5), december = try fixture.day(12, 5)
        let time = try time([
            payment(
                "Rent", "800", schedule: .monthly(every: 1, day: 5),
                changes: [
                    (slot: fixture.day(10, 5), due: nil, amount: nil),
                    (slot: november, due: nil, amount: "400"),
                    (slot: december, due: try FinancialDate(year: 2027, month: 1, day: 3), amount: nil),
                ])
        ])
        let months = try #require(time.promises.first?.months)
        #expect(Array(months.prefix(5)) == [.zero, try hours("40"), .zero, try hours("160"), try hours("80")])
        #expect(time.hours() == (try hours("840")))
    }

    @Test func aPaymentAfterTheLastDayMovesTheEnd() throws {
        let last = try fixture.day(12, 6), paid = try fixture.day(12, 20)
        let time = try time([
            payment(
                "Loan", "160", schedule: .monthly(every: 1, day: 5), lastDay: last,
                changes: [(slot: fixture.day(12, 5), due: paid, amount: nil)])
        ])
        #expect(time.promises.first?.end == .last(paid))
    }

    @Test func aPauseLeavesItsMonthsEmpty() throws {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let end = try FinancialDate(year: 2030, month: 1, day: 1)
        let plan = try plans.plan(
            "Gym", .monthly(every: 1, day: 5), anchor: plans.today, through: end,
            prices: [.init(first: plans.today, last: end, amount: "20")],
            pauses: [.init(start: fixture.day(11, 1), end: fixture.day(12, 31))])
        let months = try #require(try time([], subscriptions: [plan]).promises.first?.months)
        #expect(Array(months.prefix(4)) == [try hours("2"), .zero, .zero, try hours("2")])
    }

    @Test func aSubscriptionWithNoPriceInOneMonthMakesTheTotalUnavailable() throws {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let end = try FinancialDate(year: 2030, month: 1, day: 1)
        let plan = try plans.plan(
            "Cloud", .monthly(every: 1, day: 5), anchor: plans.today, through: end,
            prices: [
                .init(first: plans.today, last: fixture.day(12, 31), amount: "20"),
                .init(first: FinancialDate(year: 2027, month: 2, day: 1), last: end, amount: "20"),
            ])
        let time = try time([payment("Rent", "800", schedule: .monthly(every: 1, day: 5))], subscriptions: [plan])
        #expect(time.promises.map(\.name) == ["Rent", "Cloud"])
        #expect(time.promises[1].hours == nil && time.hours() == nil)
        #expect(time.hours(without: [time.promises[1].id]) == (try hours("960")))
    }

    @Test func anAmountInAnotherCurrencyIsAnEstimate() throws {
        let time = try time([
            payment("Rent", "800", schedule: .monthly(every: 1, day: 5)),
            payment("Server", "20", currency: .usd, schedule: .monthly(every: 1, day: 5)),
        ])
        #expect(time.promises.map(\.isEstimate) == [false, true])
    }

    @Test func aSubscriptionWithAPriceRangeIsAnEstimate() throws {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let end = try FinancialDate(year: 2030, month: 1, day: 1)
        let monthly = RecurrenceSchedule.monthly(every: 1, day: 5)
        let time = try time(
            [],
            subscriptions: [
                plans.steady("Video", monthly, "20", through: end),
                plans.plan(
                    "Cloud", monthly, anchor: plans.today, through: end,
                    prices: [.init(first: plans.today, last: end, amount: "10", most: "14")]),
            ])
        #expect(time.promises.map(\.name) == ["Video", "Cloud"])
        #expect(time.promises.map(\.isEstimate) == [false, true])
    }

    @Test func thePageHasASourceOnlyWithAnActiveCost() throws {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let end = try FinancialDate(year: 2030, month: 1, day: 1)
        func hasSource(_ payments: [RepeatingPaymentPlan], _ subscriptions: [SubscriptionPlan]) throws -> Bool {
            NativePromisedTime.hasSource(in: try book(payments, subscriptions))
        }
        let monthly = RecurrenceSchedule.monthly(every: 1, day: 5)
        #expect(try !hasSource([], []))
        #expect(try !hasSource([payment("Salary", "3000", schedule: monthly, direction: .receivable)], []))
        #expect(try !hasSource([], [plans.steady("Old", monthly, "9", through: end, state: .archived)]))
        #expect(try hasSource([payment("Rent", "800", schedule: monthly)], []))
        #expect(try hasSource([], [plans.steady("Music", monthly, "9", through: end)]))
    }

    @Test func incomeIsNotAPromise() throws {
        let time = try time([
            payment("Salary", "3000", schedule: .monthly(every: 1, day: 5), direction: .receivable)
        ])
        #expect(time.promises.isEmpty)
        #expect(time.hours() == .zero)
    }

    @Test func aPromiseWithoutARateMakesTheTotalUnavailableUntilItIsReleased() throws {
        let time = try time([
            payment("Rent", "800", schedule: .monthly(every: 1, day: 5), isEstimate: true),
            payment("Server", "20", currency: .usd, schedule: .monthly(every: 1, day: 5)),
        ])
        #expect(time.promises.map(\.name) == ["Rent", "Server"])
        #expect(time.promises[0].isEstimate)
        #expect(time.promises[1].hours == nil)
        #expect(time.hours() == nil && time.load() == nil)
        #expect(time.pricedHours == (try hours("960")))
        #expect(time.hours(without: [time.promises[1].id]) == (try hours("960")))
    }
}
