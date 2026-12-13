import Testing
@testable import VeyrandiUI

@Suite("Orb frame contract")
struct OrbGeometryTests {
    @Test func anAntipodalPacketStaysOnTheSphere() {
        let start = OrbPoint(horizontal: 1, vertical: 0, depth: 0)
        let end = OrbPoint(horizontal: -1, vertical: 0, depth: 0)
        let middle = OrbGeometry.surfacePoint(start, end, amount: 0.5)
        #expect(abs(middle.horizontal) < 0.000_001)
        #expect(abs(middle.vertical * middle.vertical + middle.depth * middle.depth - 1) < 0.000_001)
    }

    @Test("Each state has distinct deterministic geometry", arguments: ThinkingOrbSize.allCases)
    func distinct(size: ThinkingOrbSize) {
        let frames = ThinkingOrbState.allCases.map { OrbGeometry.frame(state: $0, size: size, time: 0.6) }
        for (index, frame) in frames.enumerated() {
            #expect(frame == OrbGeometry.frame(state: ThinkingOrbState.allCases[index], size: size, time: 0.6))
            for other in frames.prefix(index) {
                let first = occupiedCells(frame)
                let second = occupiedCells(other)
                let difference = Double(first.symmetricDifference(second).count) / Double(first.union(second).count)
                #expect(difference >= 0.2)
            }
        }
    }

    @Test("Every frame is bounded, sorted, and finite", arguments: ThinkingOrbState.allCases)
    func boundary(state: ThinkingOrbState) {
        for size in ThinkingOrbSize.allCases {
            for time in [0.0, 0.6, 1.7, 4.5, 8, 60, 3600] {
                let frame = OrbGeometry.frame(state: state, size: size, time: time)
                #expect(!frame.dots.isEmpty && frame.dots.count <= 256)
                #expect(frame.lines.count <= 64)
                #expect(frame.dots.map(\.point.depth) == frame.dots.map(\.point.depth).sorted())
                for dot in frame.dots {
                    checkPoint(dot.point)
                    #expect(dot.radius > 0 && dot.radius <= 1.2)
                    #expect(dot.opacity > 0 && dot.opacity <= 1)
                }
                let lineDepths = frame.lines.map { ($0.start.depth + $0.end.depth) / 2 }
                #expect(lineDepths == lineDepths.sorted())
                for line in frame.lines {
                    checkPoint(line.start)
                    checkPoint(line.end)
                    #expect(line.opacity > 0 && line.opacity <= 1)
                }
            }
        }
    }

    @Test("Lines and dots share one back-to-front drawing order", arguments: ThinkingOrbSize.allCases)
    func markOrder(size: ThinkingOrbSize) {
        for time in [0.0, 0.6, 1.7, 4.5] {
            let frame = OrbGeometry.frame(state: .connecting, size: size, time: time)
            let depths = frame.marks.map(\.depth)
            #expect(depths == depths.sorted())
            #expect(frame.marks.count == frame.dots.count + frame.lines.count)
        }
    }

    @Test("All modes move and use separate densities", arguments: ThinkingOrbState.allCases)
    func motion(state: ThinkingOrbState) {
        for size in ThinkingOrbSize.allCases {
            let first = OrbGeometry.frame(state: state, size: size, time: 0.6)
            #expect(first != OrbGeometry.frame(state: state, size: size, time: 1.7))
        }
        let inline = OrbGeometry.frame(state: state, size: .inline, time: 0.6)
        let regular = OrbGeometry.frame(state: state, size: .regular, time: 0.6)
        #expect(inline.dots.count < regular.dots.count)
    }

    private func occupiedCells(_ frame: OrbFrame) -> Set<Int> {
        Set(
            frame.dots.map { dot in
                let column = min(15, max(0, Int((dot.point.horizontal + 1.2) / 2.4 * 16)))
                let row = min(15, max(0, Int((dot.point.vertical + 1.2) / 2.4 * 16)))
                return row * 16 + column
            })
    }

    private func checkPoint(_ point: OrbPoint) {
        #expect(point.horizontal.isFinite && point.vertical.isFinite && point.depth.isFinite)
        #expect(abs(point.horizontal) <= 1.2 && abs(point.vertical) <= 1.2)
    }
}
