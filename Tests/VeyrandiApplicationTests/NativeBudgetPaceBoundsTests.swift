import Testing
import VeyrandiApplication
import VeyrandiCore

/// The period stepper of the budget detail stops at the data bounds (DESIGN.md section 5): Previous at the period
/// that holds the earliest record, Next at the current period or the latest period with a future-dated record.
/// Fixture: `NativeBudgetPaceFixture`, whose budget has the periods September (1 to 30) and October (1 to 31) 2026.
struct NativeBudgetPaceBoundsTests {
    /// A day as month and day of 2026.
    struct Day: Sendable {
        let month: Int
        let day: Int
    }

    struct Scenario: Sendable, CustomTestStringConvertible {
        let name: String
        let earliest: Day?
        let latest: Day?
        let today: Day
        /// The months of the first and the last period that the stepper reaches.
        let first: Int
        let last: Int
        var testDescription: String { name }
    }

    static let scenarios: [Scenario] = [
        .init(
            name: "records in the current period only", earliest: .init(month: 9, day: 2), latest: nil,
            today: .init(month: 9, day: 24), first: 9, last: 9),
        .init(
            name: "earliest record in September, today in October", earliest: .init(month: 9, day: 2), latest: nil,
            today: .init(month: 10, day: 5), first: 9, last: 10),
        .init(
            name: "earliest record in October starts the range there", earliest: .init(month: 10, day: 3),
            latest: nil, today: .init(month: 10, day: 5), first: 10, last: 10),
        .init(
            name: "an opening before the first period and a future record in October",
            earliest: .init(month: 8, day: 1), latest: .init(month: 10, day: 12), today: .init(month: 9, day: 24),
            first: 9, last: 10),
        .init(
            name: "no records stay on the current period", earliest: nil, latest: nil,
            today: .init(month: 9, day: 24), first: 9, last: 9),
        .init(
            name: "a future record after the horizon reaches the last period", earliest: .init(month: 9, day: 2),
            latest: .init(month: 12, day: 1), today: .init(month: 9, day: 24), first: 9, last: 10),
        .init(
            name: "only a future record keeps the current period in range", earliest: .init(month: 10, day: 3),
            latest: .init(month: 10, day: 3), today: .init(month: 9, day: 24), first: 9, last: 10),
        .init(
            name: "a latest record that is not in the future adds nothing", earliest: .init(month: 9, day: 2),
            latest: .init(month: 9, day: 20), today: .init(month: 9, day: 24), first: 9, last: 9),
        .init(
            name: "today before the horizon uses the first period", earliest: .init(month: 8, day: 1), latest: nil,
            today: .init(month: 8, day: 20), first: 9, last: 9),
    ]

    @Test(arguments: scenarios)
    func theBoundsFollowTheEarliestAndTheLatestRecord(_ scenario: Scenario) throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let bounds = try #require(
            NativeBudgetPace.bounds(
                in: plan, earliest: try scenario.earliest.map { try fixture.day($0.month, $0.day) },
                latest: try scenario.latest.map { try fixture.day($0.month, $0.day) },
                today: try fixture.day(scenario.today.month, scenario.today.day)))
        #expect(bounds.first == (try fixture.period(plan, scenario.first)).id)
        #expect(bounds.last == (try fixture.period(plan, scenario.last)).id)
    }

    @Test func aBudgetWithoutAnyActivePeriodHasNoBounds() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.inactivePlan(limit: "400")
        #expect(
            NativeBudgetPace.bounds(in: plan, earliest: nil, latest: nil, today: try fixture.day(9, 24)) == nil)
    }

    @Test func theRecordsOfTheReadSetTheBounds() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2), try fixture.expense("12.00", 10, 12)])
        let bounds = try #require(NativeBudgetPace.bounds(in: plan, read: read, today: try fixture.day(9, 24)))
        #expect(bounds.first == (try fixture.period(plan, 9)).id)
        #expect(bounds.last == (try fixture.period(plan, 10)).id)
    }

    @Test func anOpeningInOctoberStartsTheRangeInOctober() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [], opening: try fixture.day(10, 3))
        let bounds = try #require(NativeBudgetPace.bounds(in: plan, read: read, today: try fixture.day(10, 5)))
        #expect(bounds.first == (try fixture.period(plan, 10)).id)
        #expect(bounds.last == (try fixture.period(plan, 10)).id)
    }
}

/// The section reads the budget and the period from the financial read of its basis, because the book can be
/// ahead of the read right after an edit and the engine refuses a plan that the read does not hold.
struct NativeBudgetPaceResolveTests {
    @Test func theReadsOwnPlanAndPeriodAreUsedWhenTheBookIsAhead() throws {
        let fixture = try NativeBudgetPaceFixture()
        let held = try fixture.plan(limit: "400")
        let read = try fixture.read(held, [try fixture.expense("48.30", 9, 2)])
        let edited = try fixture.edited(held, limit: "500")
        let september = try fixture.period(edited, 9)
        #expect(september.id == (try fixture.period(held, 9)).id)
        #expect(throws: DomainValidationError.self) {
            try NativeBudgetPace.make(plan: edited, period: september, read: read, today: try fixture.day(9, 24))
        }
        let resolved = try #require(
            NativeBudgetPace.resolve(budget: edited.budget.id, period: september.id, in: read))
        #expect(resolved.plan == held)
        #expect(resolved.period.id == september.id)
        let pace = try NativeBudgetPace.make(
            plan: resolved.plan, period: resolved.period, read: read, today: try fixture.day(9, 24))
        #expect(pace.limit?.money == (try fixture.eur("400.00")))
        #expect(pace.remaining?.money == (try fixture.eur("351.70")))
    }

    @Test func aBudgetOrPeriodTheReadDoesNotHoldIsNotResolved() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [])
        let september = try fixture.period(plan, 9)
        #expect(NativeBudgetPace.resolve(budget: EntityID<Budget>(), period: september.id, in: read) == nil)
        #expect(NativeBudgetPace.resolve(budget: plan.budget.id, period: EntityID<BudgetPeriod>(), in: read) == nil)
        #expect(NativeBudgetPace.resolve(budget: plan.budget.id, period: september.id, in: read) != nil)
    }
}
