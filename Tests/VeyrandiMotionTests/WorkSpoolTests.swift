import CoreGraphics
import Foundation
import Testing

@testable import VeyrandiUI

@Suite("Spool of work time")
struct WorkSpoolTests {
    @Test(
        "One turn is one hour and each earlier work day is one mark",
        arguments: [
            (0.0, 0.0, 0.0), (0.75, 0.75, 0), (6, 6, 0), (8, 8, 0), (10, 2, 1), (62.5, 6.5, 7), (320, 8, 39),
            (328, 8, 40),
        ])
    func turnsAndMarks(hours: Double, turns: Double, marks: Double) {
        let spool = WorkSpool(hours: hours)
        #expect(spool.turns == turns)
        #expect(spool.marks == marks)
        #expect(spool.daysPerMark == 1)
    }

    @Test(
        "A mark groups whole work weeks when the days do not fit",
        arguments: [(329.0, 5), (1604, 5), (1609, 10), (4000, 15), (1e30, 2_500_000)])
    func longTimes(hours: Double, days: Int) {
        let spool = WorkSpool(hours: hours)
        #expect(spool.daysPerMark == days)
        #expect(spool.marks <= Double(WorkSpool.mostMarks))
        #expect((0...WorkSpool.day).contains(spool.turns))
    }

    @Test("A negative time draws nothing")
    func negative() { #expect(WorkSpool(hours: -3) == WorkSpool(hours: 0)) }

    @Test("The thread starts at the top, runs clockwise, and ends at the inner edge")
    func spiral() {
        let spiral = WorkSpool.Spiral(center: .zero, outer: 80, inner: 32)
        #expect(abs(spiral.point(at: 0).x) < 1e-9)
        #expect(abs(spiral.point(at: 0).y + 80) < 1e-9)
        #expect(spiral.point(at: 0.25).x > 0)
        #expect(abs(spiral.point(at: 8).y + 32) < 1e-9)
        #expect(spiral.points(from: 1, to: 1).isEmpty)
        #expect(spiral.points(from: 0, to: 2).last == spiral.point(at: 2))
    }

    @Test("The marks stay on one lap in weeks of five")
    func marks() {
        let angles = (0..<WorkSpool.mostMarks).map { WorkSpool.angle(ofMark: $0) + .pi / 2 }
        #expect(angles[0] > 0)
        #expect(angles[39] < 2 * .pi)
        #expect(angles[5] - angles[4] > angles[4] - angles[3])
    }
}
