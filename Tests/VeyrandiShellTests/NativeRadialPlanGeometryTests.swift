import CoreGraphics
import Testing

@testable import VeyrandiUI

struct NativeRadialPlanGeometryTests {
    @Test func ringsStepToRoundAmountsAndTheOuterRingCoversTheLargestValue() {
        // 36.89 / 3 = 12.3 rounds up to the step 20, so the rings are 20, 40, and 60.
        #expect(NativeRadialPlanGeometry.ringStep(largest: 36.89) == 20)
        #expect(NativeRadialPlanGeometry.ringTop(largest: 36.89) == 60)
        // 286.92 / 3 = 95.6 rounds up to 100, so the outer ring is 300.
        #expect(NativeRadialPlanGeometry.ringTop(largest: 286.92) == 300)
        // Nothing planned keeps a whole-unit step, so the ring amounts do not repeat.
        #expect(NativeRadialPlanGeometry.ringStep(largest: 0) == 1)
        for largest in [0.5, 12.98, 36.89, 100, 442.68, 6287] {
            #expect(NativeRadialPlanGeometry.ringTop(largest: largest) >= largest)
        }
    }

    @Test func spokesStartAtTwelveOClockAndRunClockwise() {
        let top = NativeRadialPlanGeometry.direction(index: 0, count: 12)
        #expect(abs(top.x) < 1e-9 && abs(top.y + 1) < 1e-9)
        let right = NativeRadialPlanGeometry.direction(index: 3, count: 12)
        #expect(abs(right.x - 1) < 1e-9 && abs(right.y) < 1e-9)
        let bottom = NativeRadialPlanGeometry.direction(index: 6, count: 12)
        #expect(abs(bottom.x) < 1e-9 && abs(bottom.y - 1) < 1e-9)
        // Three spokes: the second is 120 degrees clockwise, down and to the right (the y axis points down).
        let second = NativeRadialPlanGeometry.direction(index: 1, count: 3)
        #expect(abs(second.x - 0.8660254037844386) < 1e-9 && abs(second.y - 0.5) < 1e-9)
    }

    @Test func aValueSitsOnItsSpokeAtItsShareOfTheRadius() {
        let center = CGPoint(x: 160, y: 160)
        let half = NativeRadialPlanGeometry.point(index: 3, count: 12, fraction: 0.5, center: center, radius: 112)
        #expect(abs(half.x - 216) < 1e-9 && abs(half.y - 160) < 1e-9)
        let zero = NativeRadialPlanGeometry.point(index: 5, count: 12, fraction: 0, center: center, radius: 112)
        #expect(zero == center)
    }

    @Test func theClosedCurveWrapsAndUsesCatmullRomControls() throws {
        let square = [
            CGPoint(x: 0, y: 0), CGPoint(x: 6, y: 0), CGPoint(x: 6, y: 6),
            CGPoint(x: 0, y: 6),
        ]
        let curve = NativeRadialPlanGeometry.closedCurve(square)
        try #require(curve.count == 4)
        // First segment: start (0, 0), end (6, 0), previous (0, 6), after (6, 6).
        #expect(curve[0].control1 == CGPoint(x: 1, y: -1))
        #expect(curve[0].control2 == CGPoint(x: 5, y: -1))
        #expect(curve[0].end == square[1])
        #expect(curve[3].end == square[0])
        // Fewer than three points have no curve to smooth.
        #expect(NativeRadialPlanGeometry.closedCurve([square[0]]).map(\.end) == [square[0]])
    }
}
