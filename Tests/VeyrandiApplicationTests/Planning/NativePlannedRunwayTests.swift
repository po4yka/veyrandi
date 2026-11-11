import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The Overview Upcoming runway: fourteen days from today, each with its own items (DESIGN.md section 5).
struct NativePlannedRunwayTests {
    @Test func theRunwayHoldsFourteenDaysFromTodayWithTheirItems() throws {
        let fixture = try NativeSubscriptionPlanFixture()
        let today = fixture.today
        let rent = NativePlannedItem(
            source: .subscription(.init()), name: "Rent", date: try today.adding(days: 3),
            amount: try fixture.money("702", .eur), isEstimate: false, status: nil)
        let later = NativePlannedItem(
            source: .subscription(.init()), name: "Later", date: try today.adding(days: 14),
            amount: nil, isEstimate: false, status: nil)
        let days = try NativePlannedCalendar.runway([rent, later], from: today)
        #expect(days.count == 14)
        #expect(days.first?.date == today)
        #expect(days.last?.date == (try today.adding(days: 13)))
        #expect(days[3].items.map(\.name) == ["Rent"])
        #expect(days.flatMap(\.items).count == 1)
    }
}
