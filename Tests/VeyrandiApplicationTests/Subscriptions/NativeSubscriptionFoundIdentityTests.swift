import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeSubscriptionFoundIdentityTests {
    @Test func februaryDoesNotMoveAMonthEndSubscription() throws {
        let january = try FinancialDate(year: 2026, month: 1, day: 31)
        let february = try FinancialDate(year: 2026, month: 2, day: 28)
        let schedule = NativeSubscriptionDiscoveryReview.schedule(
            .months(1), dates: [january, february], last: february)
        #expect(schedule == .monthly(every: 1, day: 31))
    }

    @Test func aFoundSubscriptionIsIdentifiedByItsPattern() throws {
        let engine = try SubscriptionReviewEngineTests()
        let fixture = engine.fixture
        let book = try engine.expenses([
            ("Streaming club", "9.99", fixture.day(2026, 7, 10)),
            ("Streaming club", "9.99", fixture.day(2026, 8, 10)),
            ("Streaming club", "9.99", fixture.day(2026, 9, 10)),
        ])
        let found = try NativeSubscriptionDiscoveryReview.found(read: fixture.read(book), today: fixture.today)
        let first = try #require(found.first)
        #expect(first.id == first.candidate.pattern)
        let dismissed = try NativeSubscriptionDiscoveryReview.found(
            read: fixture.read(book), today: fixture.today, dismissed: [first.id])
        #expect(dismissed.isEmpty)
    }
}
