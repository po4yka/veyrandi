#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    @testable import VeyrandiUI

    /// The cover hero follows the trip: the days to the start, the day of the trip, then the route (DESIGN.md §8).
    @MainActor
    struct NativeContextCoverPhaseTests {
        private func day(_ value: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 10, day: value) }

        @Test func duringTheTripTheCoverGivesTheDayOfTheTrip() throws {
            let dates = try FinancialDateRange(start: day(2), end: day(10))
            #expect(NativeOverviewContextCover.phase(dates, today: try day(4)) == .inProgress(day: 3, dayCount: 9))
            #expect(NativeOverviewContextCover.phase(dates, today: try day(1)) == .upcoming(daysToStart: 1))
            #expect(NativeOverviewContextCover.phase(dates, today: try day(11)) == .ended)
        }
    }
#endif
