import CoreGraphics
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

struct NativeTripYearTests {
    private let today: FinancialDate

    init() throws { today = try FinancialDate(year: 2026, month: 3, day: 10) }

    private func trip(_ start: FinancialDate, _ end: FinancialDate) throws -> NativeOverviewTrip {
        try .init(
            definition: .init(name: "Trip", dates: .init(start: start, end: end), budget: Money("100", currency: .eur)))
    }

    @Test func theLineHasTwelveMonthsAroundToday() throws {
        let year = try #require(NativeTripYear([], today: today))
        #expect(year.months.first == (try FinancialDate(year: 2025, month: 10, day: 1)))
        #expect(year.months.last == (try FinancialDate(year: 2026, month: 9, day: 1)))
        #expect(year.ticks.count == 12)
        #expect(year.today > year.ticks[5])
        #expect(year.today < year.ticks[6])
    }

    @Test func aTripTakesItsDaysAndIsCutAtTheEdges() throws {
        let trips = try [
            trip(.init(year: 2026, month: 4, day: 1), .init(year: 2026, month: 4, day: 30)),
            trip(.init(year: 2025, month: 9, day: 1), .init(year: 2025, month: 10, day: 5)),
            trip(.init(year: 2025, month: 1, day: 1), .init(year: 2025, month: 1, day: 5)),
        ]
        let year = try #require(NativeTripYear(trips, today: today))
        #expect(year.spans.map(\.id) == [trips[0].id, trips[1].id])
        #expect(year.spans[0].start == year.ticks[6])
        #expect(year.spans[0].end == year.ticks[7])
        #expect(year.spans[1].start == 0)
    }

    @Test func todayRidesOnTheArcOfTheTripInProgress() throws {
        let open = try trip(.init(year: 2026, month: 3, day: 1), .init(year: 2026, month: 3, day: 19))
        let year = try #require(NativeTripYear([open], today: today))
        let arc = year.arc(year.spans[0], width: 365, rise: 36)
        #expect(abs(year.head(width: 365, rise: 36).lift - arc.height) < 0.01)
        #expect(try #require(NativeTripYear([], today: today)).head(width: 365, rise: 36).lift == 0)
    }

    @Test func aShortTripIsCompleteOnTheDayAfterItsEnd() throws {
        let past = try trip(today.adding(days: -3), today.adding(days: -1))
        let year = try #require(NativeTripYear([past], today: today))
        #expect(year.arc(year.spans[0], width: 330, rise: 36).width == 12)
        #expect(year.passed(year.spans[0]) == 1)
        let next = try trip(today.adding(days: 1), today.adding(days: 3))
        let ahead = try #require(NativeTripYear([next], today: today))
        #expect(ahead.passed(ahead.spans[0]) == 0)
    }

    @Test func aShortTripAtTheEndStaysOnTheLine() throws {
        let last = try trip(.init(year: 2026, month: 9, day: 30), .init(year: 2026, month: 9, day: 30))
        let year = try #require(NativeTripYear([last], today: today))
        let arc = year.arc(year.spans[0], width: 365, rise: 36)
        #expect(arc.width == 12)
        #expect(arc.maxX == 365)
        #expect(arc.maxY == 36)
    }
}
