import CoreGraphics
import Testing

@testable import VeyrandiUI

@Suite("Balance level")
struct NativeBalanceLevelTests {
    private let area = CGRect(x: 0, y: 0, width: 300, height: 100)

    private func level(_ opening: Double, _ closings: [Double], firstCurrentDay: Int = 0) throws -> NativeBalanceLevel {
        try #require(NativeBalanceLevel(opening: opening, closings: closings, firstCurrentDay: firstCurrentDay))
    }

    @Test("A balance without records is one level at half height", arguments: [8_700.0, 0, -40])
    func aBalanceWithoutRecordsIsLevel(_ opening: Double) throws {
        let level = try level(opening, Array(repeating: opening, count: 30))
        let line = NativeBalanceBend(from: level, to: level).outline(progress: 1, in: area)
        #expect(level.steps.count == 1)
        #expect(Set(line.map(\.y)).count == 1)
        #expect(line.first?.x == 0)
        #expect(line.last?.x == 300)
        if opening >= 0 { #expect(line.first?.y == 50) }
    }

    @Test("A record steps in the middle of its day, also on the day the account opens")
    func aRecordStepsInTheMiddleOfItsDay() throws {
        #expect(try level(100, [50]).steps.map(\.place) == [0, 0.5])
        #expect(try level(100, [100, 100, 100, 50]).steps.map(\.place) == [0, 0.875])
    }

    @Test("A small record makes a small bend")
    func aSmallRecordMakesASmallBend() throws {
        let small = try level(10_000, [10_000, 9_990])
        let large = try level(10_000, [10_000, 4_000])
        #expect(abs(small.height(on: 0) - small.height(on: 1) - 0.05) < 1e-9)
        #expect(abs(large.height(on: 0) - large.height(on: 1) - 1) < 1e-9)
    }

    @Test("A negative balance shows the zero line inside the scale")
    func aNegativeBalanceShowsZero() throws {
        #expect(try level(300, [300, 100]).zero == nil)
        let crossed = try level(300, [300, -100])
        #expect(crossed.zero == 0.25)
        #expect(try level(-300, [-100, -200]).height(of: 0) == 1)
    }

    @Test("The current month starts at its first day")
    func theCurrentMonthStartsAtItsFirstDay() throws {
        #expect(try level(5, [5, 5, 5, 5], firstCurrentDay: 3).current == 0.75)
    }

    @Test("A place on the line gives its day, and the ends stay inside")
    func aPlaceGivesItsDay() throws {
        let level = try level(1, [1, 2, 3, 4])
        #expect([-0.1, 0, 0.3, 0.99, 1].map { level.day(at: $0) } == [0, 0, 1, 3, 3])
        #expect(level.place(of: 1) == 0.375)
    }

    @Test("The bend starts at the old line and ends at the new one")
    func theBendJoinsBothLines() throws {
        let old = try level(100, [100, 100, 100, 100])
        let new = try level(100, [100, 100, 100, 50])
        let bend = NativeBalanceBend(from: old, to: new)
        #expect(Set(bend.outline(progress: 0, in: area).map(\.y)) == [50])
        #expect(
            bend.outline(progress: 1, in: area).last
                == NativeBalanceBend(from: new, to: new).outline(progress: 1, in: area).last)
        #expect(bend.outline(progress: 1, in: area).last?.y == 100)
        #expect(bend.outline(progress: 1, in: area).first?.y == 0)
    }

    @Test(
        "The bend spreads from the first changed day",
        arguments: [
            ([100, 100, 100, 50], 0.875), ([100, 50, 50, 50], 0.375), ([100, 100, 100, 100], 1),
        ] as [([Double], Double)])
    func theBendSpreadsFromTheRecord(_ closings: [Double], _ origin: Double) throws {
        let bend = NativeBalanceBend(from: try level(100, [100, 100, 100, 100]), to: try level(100, closings))
        #expect(bend.origin == origin)
        #expect(bend.part(at: origin, progress: 0.25) > bend.part(at: 0, progress: 0.25))
        #expect(bend.part(at: 0, progress: 1) == 1)
        #expect(bend.part(at: 1, progress: 1) == 1)
    }

    @Test("A history with no days has no level")
    func noDaysNoLevel() {
        #expect(NativeBalanceLevel(opening: 1, closings: [], firstCurrentDay: 0) == nil)
    }
}
