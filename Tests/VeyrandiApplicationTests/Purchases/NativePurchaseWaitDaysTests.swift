import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchaseWaitDaysTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    /// Clocks in Berlin go back on 25 October 2026, so these seven days have 169 hours.
    @Test func aWaitAcrossAClockChangeCountsCalendarDays() throws {
        let start = try fixture.berlin(10, 22, 19, 30)
        let wait = try NativePurchaseWait(
            name: "Desk", price: fixture.money("240.00"), startedAt: start, tierDays: 7,
            timeZoneIdentifier: "Europe/Berlin")
        #expect(wait.endsAt.timeIntervalSince(start) == 169 * 3600)
        #expect(wait.daysLeft(at: start) == 7)
        #expect(wait.daysLeft(at: start.addingTimeInterval(1)) == 7)
        #expect(wait.daysLeft(at: wait.endsAt.addingTimeInterval(-60)) == 1)
        #expect(wait.daysLeft(at: wait.endsAt) == 0)
    }
}
