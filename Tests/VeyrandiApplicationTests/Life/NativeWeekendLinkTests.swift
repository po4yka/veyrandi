import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A weekend window can name one savings goal and one habit of the same book.
struct NativeWeekendLinkTests {
    static let instant = Date(timeIntervalSince1970: 1_792_000_000)

    static func habit() throws -> NativeHabit {
        try NativeHabit(
            name: "Coffee out", schedule: .weekly(every: 1, weekdays: [6]),
            starts: FinancialDate(year: 2026, month: 10, day: 10), currency: .eur, createdAt: instant)
    }

    static func window(goal: EntityID<SavingsGoal>? = nil, habit: EntityID<HabitRule>? = nil) throws
        -> NativeWeekendWindow
    {
        let saturday = try FinancialDate(year: 2026, month: 10, day: 10)
        return NativeWeekendWindow(
            name: "Quiet weekend", dates: try .init(start: saturday, end: saturday.adding(days: 1)), goal: goal,
            habit: habit)
    }

    @Test func aWindowLinksAHabitOfTheSameBook() throws {
        let habit = try Self.habit()
        try NativeLifeBook(weekendWindows: [try Self.window(goal: .init(), habit: habit.id)], habits: [habit])
            .validate()
    }

    @Test func aWindowCannotLinkAHabitThatTheBookDoesNotHave() throws {
        let book = NativeLifeBook(weekendWindows: [try Self.window(habit: .init())])
        #expect(throws: DomainValidationError.missingReference("weekend habit")) { try book.validate() }
    }

    @Test func restoreKeepsTheHabitAndDropsAGoalThatTheRestoreDidNotKeep() throws {
        let fixture = try NativeEntryFixture()
        let ledger = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let rebuilt = try LedgerRestore.rebuild(ledger, destination: SpaceID())
        let habit = try Self.habit()
        let book = NativeLifeBook(weekendWindows: [try Self.window(goal: .init(), habit: habit.id)], habits: [habit])
        let restored = try book.restoring(from: fixture.space, using: rebuilt)
        #expect(restored.weekendWindows.first?.goal == nil)
        #expect(restored.weekendWindows.first?.habit == habit.id)
    }
}
