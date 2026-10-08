import CoreGraphics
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
        #expect(frame.batches(size: .regular).count == 2)
        #expect(frame.batches(size: .regular).flatMap(\.marks) == frame.marks)
    }

    @Test("Batches keep depth order and merge dense frames into fewer draw calls", arguments: ThinkingOrbState.allCases)
    func batches(state: ThinkingOrbState) {
        for size in ThinkingOrbSize.allCases {
            for time in [0.0, 0.6, 1.7, 4.5] {
                let frame = OrbGeometry.frame(state: state, size: size, time: time)
                let batches = frame.batches(size: size)
                checkOrdering(frame: frame, batches: batches, size: size)
                for batch in batches {
                    #expect(!batch.marks.isEmpty)
                    for mark in batch.marks {
                        #expect(mark.kind == batch.kind)
                        #expect(abs(mark.opacity - batch.opacity) <= OrbBatch.opacityStep / 2)
                        #expect(abs(mark.visibility - batch.visibility) <= OrbBatch.opacityStep / 2)
                    }
                }
                #expect(batches.count <= frame.marks.count)
                if frame.marks.count >= 96 {
                    #expect(batches.count * 2 <= frame.marks.count)
                }
            }
        }
    }

    private func checkOrdering(frame: OrbFrame, batches: [OrbBatch], size: ThinkingOrbSize) {
        let original = frame.marks
        let output = batches.flatMap(\.marks)
        #expect(output.count == original.count)
        var remaining = Array(original.indices)
        var batchIndices = Array(repeating: -1, count: original.count)
        for (batchIndex, batch) in batches.enumerated() {
            for mark in batch.marks {
                guard let match = remaining.firstIndex(where: { original[$0] == mark }) else {
                    Issue.record("Batch contains an extra mark.")
                    return
                }
                batchIndices[remaining.remove(at: match)] = batchIndex
            }
        }
        #expect(remaining.isEmpty)
        let bounds = original.map { renderedBounds($0, size: size) }
        for near in original.indices {
            for far in 0..<near where bounds[far].intersects(bounds[near]) {
                #expect(batchIndices[far] < batchIndices[near])
            }
        }
    }

    private func renderedBounds(_ mark: OrbMark, size: ThinkingOrbSize) -> CGRect {
        let scale = size.points * 0.38
        let path: CGPath
        switch mark {
        case .dot(let dot):
            let rect = CGRect(
                x: dot.point.horizontal * scale - dot.radius, y: dot.point.vertical * scale - dot.radius,
                width: dot.radius * 2, height: dot.radius * 2)
            path = CGPath(ellipseIn: rect, transform: nil)
        case .line(let line):
            let stroke = CGMutablePath()
            stroke.move(to: CGPoint(x: line.start.horizontal * scale, y: line.start.vertical * scale))
            stroke.addLine(to: CGPoint(x: line.end.horizontal * scale, y: line.end.vertical * scale))
            path = stroke.copy(
                strokingWithWidth: size == .inline ? 0.5 : 0.75, lineCap: .butt, lineJoin: .miter, miterLimit: 10)
        }
        return path.boundingBoxOfPath.insetBy(dx: -0.5, dy: -0.5)
    }

    @Test("Disjoint equal-style marks can cross other disjoint styles")
    func disjoint() {
        let frame = OrbFrame(dots: [dot(-1, opacity: 0.8), dot(0, opacity: 0.4), dot(1, opacity: 0.8)])
        let batches = frame.batches(size: .regular)
        #expect(batches.count == 2)
        #expect(batches.first?.marks.count == 2)
        #expect(frame.batches(size: .regular, scale: 0).count == 3)
        checkOrdering(frame: frame, batches: batches, size: .regular)
    }

    @Test("An intermediate overlap blocks reordering even when endpoints do not overlap")
    func transitiveOcclusion() {
        let frame = OrbFrame(dots: [dot(0, opacity: 0.8), dot(0.12, opacity: 0.4), dot(0.24, opacity: 0.8)])
        let batches = frame.batches(size: .regular)
        #expect(batches.count == 3)
        #expect(batches.flatMap(\.marks) == frame.marks)
    }

    @Test("Crossing strokes and antialiased edges retain separate depth-ordered paths")
    func strokesAndEdges() {
        let line = OrbLine(
            start: OrbPoint(horizontal: -1, vertical: 0, depth: 0),
            end: OrbPoint(horizontal: 1, vertical: 0, depth: 0), opacity: 0.4)
        let frame = OrbFrame(
            dots: [dot(0, opacity: 0.8, depth: -1), dot(0, opacity: 0.8, depth: 1)], lines: [line])
        let batches = frame.batches(size: .regular)
        #expect(batches.count == 3)
        #expect(batches.flatMap(\.marks) == frame.marks)
        let edge = OrbFrame(dots: [dot(0, opacity: 0.8, radius: 0.2), dot(0.055, opacity: 0.8, radius: 0.2)])
        #expect(edge.batches(size: .regular).count == 2)
    }

    private func dot(_ horizontal: Double, opacity: Double, depth: Double = 0, radius: Double = 1) -> OrbDot {
        OrbDot(point: OrbPoint(horizontal: horizontal, vertical: 0, depth: depth), radius: radius, opacity: opacity)
    }

    @Test("All patterns together need less than a third of the draw calls")
    func total() {
        var marks = 0
        var batches = 0
        for state in ThinkingOrbState.allCases {
            for size in ThinkingOrbSize.allCases {
                let frame = OrbGeometry.frame(state: state, size: size, time: 0.6)
                marks += frame.marks.count
                batches += frame.batches(size: size).count
                print("Batch count \(state) \(size): \(frame.batches(size: size).count)/\(frame.marks.count)")
            }
        }
        print("All batch counts: \(batches)/\(marks)")
        #expect(batches * 3 < marks)
    }
}
