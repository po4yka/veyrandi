import Testing

@testable import VeyrandiUI

@Suite("Gather math (docs/specs/native-charts.md)")
struct LumenGatherMathTests {
    static func gather(_ totals: [Double], guide: [Double] = [], count: Int? = nil) -> LumenGather {
        LumenGather(
            count: count ?? totals.count, totals: totals, guide: guide,
            stops: totals.indices.map { $0...$0 })
    }

    @Test("Each day adds the threads of its part of the total, and they run to the last day")
    func branches() {
        let gather = Self.gather([25, 25, 100])
        #expect(gather.threads.count == LumenGather.ranks)
        #expect(gather.threads.filter { $0.days.lowerBound == 0 }.count == LumenGather.ranks / 4)
        #expect(!gather.threads.contains { $0.days.lowerBound == 1 })
        #expect(gather.threads.allSatisfy { $0.days.upperBound == 2 })
    }

    @Test("A refund ends the threads above the new total")
    func refund() {
        let gather = Self.gather([100, 50])
        #expect(gather.threads.filter { $0.days == 0...0 }.count == LumenGather.ranks / 2)
        #expect(gather.threads.filter { $0.days == 0...1 }.count == LumenGather.ranks / 2)
    }

    @Test("The usual level and the total share one scale")
    func guide() {
        let gather = Self.gather([50], guide: [20, 200], count: 2)
        #expect(gather.level(on: 0) == 0.25)
        #expect(gather.guide == [0.1, 1])
        #expect(gather.now == 0)
    }

    @Test("A total that is not above zero has the flat form with its days")
    func flat() {
        let gather = Self.gather([10, -5], count: 5)
        #expect(gather.isFlat)
        #expect(gather.now == 1)
        #expect(gather.stops.count == 2)
        #expect(Self.gather([0, 0]).isFlat)
    }

    @Test("A touch finds the nearest day or month with records")
    func touch() {
        let gather = LumenGather(count: 10, now: 9, stops: [1...1, 4...6])
        #expect(gather.nearest(to: 0) == 0)
        #expect(gather.nearest(to: 0.6) == 1)
        #expect(gather.nearest(to: 1) == 1)
        #expect(LumenGather(count: 10, now: 9, stops: []).nearest(to: 0.5) == nil)
    }

    @Test("A step moves through the days and stops at each end")
    func step() {
        let gather = LumenGather(count: 10, now: 9, stops: [1...1, 4...4])
        #expect(gather.step(from: nil, forward: true) == 0)
        #expect(gather.step(from: nil, forward: false) == 1)
        #expect(gather.step(from: 0, forward: true) == 1)
        #expect(gather.step(from: 1, forward: true) == nil)
        #expect(gather.step(from: 0, forward: false) == nil)
    }
}
