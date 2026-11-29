import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalyticsAvailabilityTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test func scopesNeedAWeekdayFromOneToSeven() throws {
        let scope = try #require(
            NativeAnalyticsScope.ifValid(range: .month, containing: day(2026, 9, 24), firstWeekday: 2))
        #expect(scope.period.start == (try day(2026, 9, 1)))
        #expect(scope.period.end == (try day(2026, 9, 30)))
        #expect(NativeAnalyticsScope.ifValid(range: .week, containing: try day(2026, 9, 24), firstWeekday: 0) == nil)
        #expect(NativeAnalyticsScope.ifValid(range: .year, containing: try day(2026, 9, 24), firstWeekday: 8) == nil)
    }

    @Test func boundsListScopesFromTheLatestBack() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let bounds = try #require(
            NativeAnalyticsBounds.ifAvailable(read: fixture.read(book), today: day(2026, 11, 5)))
        #expect(bounds.earliest == (try day(2026, 9, 24)))
        #expect(bounds.latest == (try day(2026, 11, 5)))
        let scopes = try #require(bounds.scopesIfAvailable(range: .month, firstWeekday: 2))
        #expect(scopes.map(\.period.start.month) == [11, 10, 9])
        #expect(bounds.scopesIfAvailable(range: .month, firstWeekday: 0) == nil)
    }

    @Test func negationFlipsTheSign() throws {
        let five = ExactQuantity(value: ExactRational(try ExactDecimal("5")), unit: .scalar)
        let minusFive = ExactQuantity(value: ExactRational(try ExactDecimal("-5")), unit: .scalar)
        #expect(five.negatedIfRepresentable == minusFive)
    }

    @Test func subscriptionPlanProjectsActivePlans() throws {
        let fixture = try NativeSubscriptionPlanFixture()
        let plan = try fixture.steady(
            "Music", .monthly(every: 1, day: 5), "10", through: fixture.day(2027, 9, 24))
        let projected = try #require(
            NativeSubscriptionPlan.ifAvailable(plans: [plan], today: fixture.today, reportingCurrency: .eur))
        #expect(projected == (try fixture.project([plan])))
    }
}
