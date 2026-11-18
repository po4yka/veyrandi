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

    /// Clocks in Berlin go from 02:00 to 03:00 on 28 March 2027, so 02:30 does not exist on the end date.
    @Test func aWaitThatEndsInAClockGapEndsAtTheFirstValidMinuteAfterIt() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        func local(_ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
            try #require(
                calendar.date(from: DateComponents(year: 2027, month: 3, day: day, hour: hour, minute: minute)))
        }
        let end = try NativeWaitTiers.end(of: local(21, 2, 30), days: 7, timeZoneIdentifier: "Europe/Berlin")
        #expect(end == (try local(28, 3, 0)))
        // A local time that exists is not moved.
        let later = try NativeWaitTiers.end(of: local(21, 3, 30), days: 7, timeZoneIdentifier: "Europe/Berlin")
        #expect(later == (try local(28, 3, 30)))
        let before = try NativeWaitTiers.end(of: local(21, 1, 30), days: 7, timeZoneIdentifier: "Europe/Berlin")
        #expect(before == (try local(28, 1, 30)))
    }

    /// Clocks in Santiago go from 24:00 to 01:00 at the start of 6 September 2026, so 00:30 does not exist.
    @Test func aClockGapAtMidnightAlsoEndsAtTheFirstValidMinute() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Santiago"))
        let start = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 8, day: 30, hour: 0, minute: 30)))
        let end = try NativeWaitTiers.end(of: start, days: 7, timeZoneIdentifier: "America/Santiago")
        let parts = calendar.dateComponents([.month, .day, .hour, .minute], from: end)
        #expect(parts == DateComponents(month: 9, day: 6, hour: 1, minute: 0))
    }
}
