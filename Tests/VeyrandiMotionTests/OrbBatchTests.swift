import Testing
@testable import VeyrandiUI

@Suite("Orb draw batches")
struct OrbBatchTests {
    @Test("Visibility changes cannot disappear inside a shared draw batch")
    func visibility() {
        let point = OrbPoint(horizontal: 0, vertical: 0, depth: 0)
        let frame = OrbFrame(dots: [
            OrbDot(point: point, radius: 1, opacity: 0.8, visibility: 0),
            OrbDot(point: point, radius: 1, opacity: 0.8, visibility: 1),
        ])
        #expect(frame.batches.count == 2)
        #expect(frame.batches.flatMap(\.marks) == frame.marks)
    }

    @Test("Batches keep depth order and merge dense frames into fewer draw calls", arguments: ThinkingOrbState.allCases)
    func batches(state: ThinkingOrbState) {
        for size in ThinkingOrbSize.allCases {
            for time in [0.0, 0.6, 1.7, 4.5] {
                let frame = OrbGeometry.frame(state: state, size: size, time: time)
                let batches = frame.batches
                #expect(batches.flatMap(\.marks) == frame.marks)
                for batch in batches {
                    #expect(!batch.marks.isEmpty)
                    for mark in batch.marks {
                        #expect(mark.kind == batch.kind)
                        #expect(abs(mark.opacity - batch.opacity) <= OrbBatch.opacityStep / 2)
                    }
                }
                #expect(batches.count <= frame.marks.count)
                if frame.marks.count >= 96 {
                    #expect(batches.count * 2 <= frame.marks.count)
                }
            }
        }
    }

    @Test("All patterns together need less than a third of the draw calls")
    func total() {
        let frames = ThinkingOrbState.allCases.flatMap { state in
            ThinkingOrbSize.allCases.map { OrbGeometry.frame(state: state, size: $0, time: 0.6) }
        }
        let marks = frames.map(\.marks.count).reduce(0, +)
        let batches = frames.map(\.batches.count).reduce(0, +)
        #expect(batches * 3 < marks)
    }
}
