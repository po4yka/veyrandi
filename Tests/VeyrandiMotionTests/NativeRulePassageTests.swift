import Testing

@testable import VeyrandiUI

@Suite("Rule passage (docs/specs/service-models.md)")
struct NativeRulePassageTests {
    private static func passage(_ time: Double, gates: Int = 2) -> NativeRulePassage {
        .init(gates: gates, width: 300, time: time)
    }

    @Test("The first and the last frame show the sorted rule with no record on the thread")
    func still() {
        for time in [0.0, 1.0] {
            let frame = Self.passage(time)
            #expect(!frame.moving)
            #expect(frame.fill == 1)
            #expect(frame.lift(0) == 0 && frame.lift(1) == 0)
        }
        #expect(Self.passage(1).painted == Self.passage(1).goal)
        #expect(Self.passage(0).drained == 1)
    }

    @Test("The record passes each condition in order and takes the result only after the last one")
    func order() {
        let frames = (1..<200).map { Self.passage(Double($0) / 200) }
        #expect(zip(frames, frames.dropFirst()).allSatisfy { $0.record <= $1.record })
        for frame in frames where frame.record <= NativeRulePassage.center(1) { #expect(frame.sorted == 0) }
        let first = frames.max { $0.lift(0) < $1.lift(0) }, second = frames.max { $0.lift(1) < $1.lift(1) }
        #expect((first?.time ?? 1) < (second?.time ?? 0))
        #expect(frames.contains { $0.moving && $0.sorted == 1 && $0.fill == 0 })
        #expect(frames.allSatisfy { ($0.tail?.upperBound ?? 0) <= $0.turn })
    }

    @Test("A row that is narrower than its marks keeps the thread inside its goal")
    func narrow() {
        let frame = NativeRulePassage(gates: 3, width: 40, time: 1)
        #expect(frame.goal == frame.turn && frame.painted == frame.goal)
    }
}
