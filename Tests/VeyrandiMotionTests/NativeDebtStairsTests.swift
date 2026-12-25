import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiUI

struct NativeDebtStairsTests {
    private let old = NativeDebtStairs(
        treads: [.init(start: 0, level: 1), .init(start: 0.6, level: 0.5), .init(start: 1, level: 0)], today: 0.4,
        ends: true)
    private let new = NativeDebtStairs(
        treads: [
            .init(start: 0, level: 1), .init(start: 0.4, level: 0.75), .init(start: 0.6, level: 0.25),
            .init(start: 1, level: 0),
        ], today: 0.4, ends: true)

    @Test func theLevelHoldsUntilTheNextStep() {
        #expect(new.level(at: 0) == 1)
        #expect(new.level(at: 0.39) == 1)
        #expect(new.level(at: 0.4) == 0.75)
        #expect(new.level(at: 1) == 0)
        #expect(new.step(at: 0.2) == nil)
        #expect(new.step(at: 0.5) == 0)
        #expect(new.step(at: 1) == 2)
    }

    @Test func theLastStepHasATapAreaBeforeItsPlace() {
        #expect(new.step(at: 0.95) == 1)
        #expect(new.step(at: 0.95, reach: 0.06) == 2)
        #expect(new.step(at: 0.5, reach: 0.06) == 0)
    }

    @Test func aCourseWithNoForecastEndsToday() throws {
        let day = { (day: Int) in try FinancialDate(year: 2026, month: 1, day: day) }
        let amount = { (value: String) in MoneyCalculations.quantity(try Money(value, currency: .eur)) }
        let course = try NativeDebtCourse(
            borrowed: amount("400"), repaid: amount("100"), opened: day(1), today: day(11),
            recorded: [.init(date: day(6), left: amount("300"))], planned: [])
        let stairs = NativeDebtStairs(course)
        #expect(stairs.today == 1)
        #expect(!stairs.ends)
        #expect(stairs.treads.last == .init(start: 0.5, level: 0.75))
    }

    @Test func theTurnStartsOnTheOldStairsAndEndsOnTheNewStairs() {
        let level = { (progress: Double, place: Double) in
            NativeDebtStairs.corners(from: old, to: new, progress: progress, in: 0...1).last { $0.place <= place }?
                .level
        }
        #expect(level(0, 0.5) == 1)
        #expect(level(0.5, 0.5) == 0.875)
        #expect(level(1, 0.5) == 0.75)
        #expect(level(1, 1) == 0)
    }

    @Test func aStairNeverRises() {
        for progress in [0, 0.25, 0.5, 0.75, 1] {
            let levels = NativeDebtStairs.corners(from: old, to: new, progress: progress, in: 0...1).map(\.level)
            #expect(zip(levels, levels.dropFirst()).allSatisfy { $0 >= $1 })
        }
    }

    @Test func aPartOfTheStairsStartsAtTheLevelOfItsFirstPlace() {
        let corners = NativeDebtStairs.corners(from: new, to: new, progress: 1, in: 0.4...1)
        #expect(corners.first == .init(place: 0.4, level: 0.75))
        #expect(corners.last?.place == 1)
    }
}
