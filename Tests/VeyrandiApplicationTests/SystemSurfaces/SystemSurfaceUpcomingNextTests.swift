import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// "When is rent due?" reads the next upcoming occurrence with that title (card use cases, Siri rent).
struct SystemSurfaceUpcomingNextTests {
    private func item(_ title: String, day: Int) throws -> SystemSurfaceUpcoming.Item {
        .init(
            id: "\(title)-\(day)", date: try FinancialDate(year: 2026, month: 10, day: day), title: title, amount: nil,
            kind: .subscription, eventID: nil, subscriptionID: nil, accountName: "Everyday")
    }

    @Test func theNextOccurrenceOfATitleIsTheEarliestOne() throws {
        let upcoming = SystemSurfaceUpcoming(
            horizonEnd: try FinancialDate(year: 2026, month: 10, day: 31), total: nil,
            items: [try item("Video", day: 2), try item("Rent", day: 30), try item("Rent", day: 1)])
        #expect(upcoming.next(titled: "rent")?.id == "Rent-1")
        #expect(upcoming.next(titled: "Gym") == nil)
        #expect(upcoming.titles == ["Rent", "Video"])
    }
}
