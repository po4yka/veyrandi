import Testing
import VeyrandiApplication
import VeyrandiCore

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
        let start = try FinancialDate(year: 2026, month: 10, day: 1)
        func answer(_ title: String, on day: Int) throws -> SystemSurfaceUpcoming.DueAnswer {
            upcoming.answer(titled: title, on: try .init(year: 2026, month: 10, day: day), snapshotDay: start)
        }
        #expect(try answer("rent", on: 1) == .payment(item("Rent", day: 1)))
        #expect(try answer("rent", on: 2) == .noneDue)
        #expect(try answer("Gym", on: 18) == .noneDue)
        #expect(try answer("Gym", on: 19) == .needsUpdate)
        #expect(try answer("rent", on: 19) == .payment(item("Rent", day: 30)))
        #expect(try upcoming.answer(titled: "Rent", on: start.adding(days: -1), snapshotDay: start) == .needsUpdate)
        #expect(upcoming.titles == ["Rent", "Video"])
    }
}
