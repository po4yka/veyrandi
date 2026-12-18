import SwiftUI
import Testing
@testable import VeyrandiUI

@Suite("Motion tokens (DESIGN.md section 10)")
struct MotionTokenTests {
    @Test("The durations are the section 10 review values")
    func durations() {
        #expect(Motion.fast == .milliseconds(120))
        #expect(Motion.short == .milliseconds(200))
        #expect(Motion.medium == .milliseconds(350))
        #expect(Motion.long == .milliseconds(450))
        #expect(Motion.reduced == .milliseconds(100))
        #expect(Motion.stagger == .milliseconds(18))
        #expect(Motion.menuFrom == 0.92)
    }

    @Test("A motion phase follows travel in either direction and stops at its ends")
    func phase() {
        let forward = (0...100).map { Motion.phase(Double($0) / 100, in: 0.25...0.75) }
        #expect(forward == forward.sorted())
        #expect(forward[25] == 0)
        #expect(forward[50] == 0.5)
        #expect(forward[75] == 1)
        #expect(Motion.phase(-1) == 0)
        #expect(Motion.phase(2) == 1)
        #expect(Motion.phase(0.5, in: 0.5...0.5) == 1)
        for step in [10, 30, 50, 90] {
            #expect(abs(forward[step] + forward[100 - step] - 1) < 1e-8)
        }
    }

    @Test("The settle time for a progress is the inverse of the settle curve")
    func settleTime() {
        #expect(Motion.settleTime(reaching: 0) < 0.001)
        #expect(Motion.settleTime(reaching: 1) > 0.999)
        #expect(Motion.settleTime(reaching: -1) < 0.001)
        let half = Motion.settleTime(reaching: 0.5)
        #expect(half > 0.15 && half < 0.35)
        let steps = stride(from: 0.0, through: 1.0, by: 0.1).map { Motion.settleTime(reaching: $0) }
        #expect(steps == steps.sorted())
        for fraction in [0.1, 0.5, 0.9] {
            #expect(abs(Motion.unitCurve.value(at: Motion.settleTime(reaching: fraction)) - fraction) < 0.001)
        }
    }

    @Test("The settle curve has no overshoot and the select spring has the small bounce")
    func curves() {
        #expect(Motion.settleCurve == MotionCurve(0.22, 0.61, 0.36, 1))
        #expect(Motion.selectBounce == 0.1)
        #expect(Motion.seconds(Motion.medium) == 0.35)
        #expect(Motion.seconds(Motion.short) == 0.2)
    }
}
