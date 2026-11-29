import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningAgendaCompanionTests {
    private let book: LedgerBook

    init() throws { book = try LedgerBook(spaceID: SpaceID()) }

    @Test func anAgendaMatchesTheThrowingCallAndEndsAtTheLastDate() throws {
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let expected = try NativePlannedCalendar.agenda(in: book, today: today)
        #expect(NativePlannedCalendar.agendaIfAvailable(in: book, today: today) == expected)
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(NativePlannedCalendar.agendaIfAvailable(in: book, today: last) == nil)
    }

    @Test func theDaysOfAWeekCoverEachDateOfTheWeek() throws {
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let week = try NativeCalendarWeek(containing: today, firstWeekday: 2)
        let days = NativePlannedCalendar.days(of: week, in: book, today: today)
        #expect(days.map(\.date) == week.days)
        #expect(days.allSatisfy { $0.items.isEmpty })
    }

    @Test func aPlannedDayKeepsItsDateAndItems() throws {
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let day = try #require(NativePlannedDay.ifValid(date: date, items: []))
        #expect(day.date == date && day.items.isEmpty && day.totals.isEmpty)
    }

    @Test func aWeekMovesByWholeWeeksUnlessTheDateRunsOut() throws {
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let moved = try #require(NativeCalendarWeek.ifAvailable(containing: today, firstWeekday: 2, movedBy: 1))
        let expected = try NativeCalendarWeek(containing: today, firstWeekday: 2).moved(by: 1)
        #expect(moved == expected)
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(NativeCalendarWeek.ifAvailable(containing: last, firstWeekday: 2, movedBy: 1) == nil)
    }
}
