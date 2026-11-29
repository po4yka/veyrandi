import Foundation
import Testing
@testable import VeyrandiUI

@Suite("Tilt filter of the light optics")
struct LumenTiltFilterTests {
    private static let interval = 1.0 / 60.0

    @Test("A steady tilt stays the same")
    func steady() {
        var filter = LumenTiltFilter()
        var last = 0.0
        for _ in 0..<60 { last = filter.next(0.2, after: Self.interval) }
        #expect(abs(last - 0.2) < 1e-12)
    }

    @Test("A hand that shakes moves the value much less than the samples move")
    func jitter() {
        var filter = LumenTiltFilter()
        var low = Double.infinity
        var high = -Double.infinity
        for index in 0..<240 {
            let sample = 0.002 * (index.isMultiple(of: 2) ? 1.0 : -1.0)
            let value = filter.next(sample, after: Self.interval)
            if index >= 60 {
                low = min(low, value)
                high = max(high, value)
            }
        }
        #expect(high - low < 0.25 * 0.004)
    }

    @Test("A quick tilt arrives in a short time")
    func follows() {
        var filter = LumenTiltFilter()
        var value = 0.0
        for index in 0..<21 {
            let sample = index < 12 ? 0.3 * Double(index) / 12 : 0.3
            value = filter.next(sample, after: Self.interval)
        }
        #expect(abs(value - 0.3) < 0.03)
    }
}

@Suite("Tilt angles of the light optics")
struct LumenTiltAngleTests {
    private static func gravity(pitch: Double, roll: Double = 0) -> SIMD3<Double> {
        SIMD3(sin(roll), -cos(pitch) * cos(roll), -sin(pitch) * cos(roll))
    }

    @Test("An upright device has no angle, and back and forward have opposite signs")
    func pitch() {
        let upright = LumenTiltAngle.angles(gravity: Self.gravity(pitch: 0))
        let back = LumenTiltAngle.angles(gravity: Self.gravity(pitch: 0.35))
        let forward = LumenTiltAngle.angles(gravity: Self.gravity(pitch: -0.35))
        #expect(abs(upright.x) < 1e-12 && abs(upright.y) < 1e-12)
        #expect(abs(back.y - 0.35) < 1e-9)
        #expect(abs(forward.y + 0.35) < 1e-9)
    }

    @Test("The same lean gives the same angle at each way to hold the device")
    func anyRest() {
        for rest in [0.1, 0.8, 1.5] {
            let lean = LumenTiltAngle.lean(
                from: LumenTiltAngle.angles(gravity: Self.gravity(pitch: rest)),
                to: LumenTiltAngle.angles(gravity: Self.gravity(pitch: rest + 0.2)))
            #expect(abs(lean.y - 0.2) < 1e-9)
        }
    }

    @Test("A roll to the right is positive, and the lean has no jump at half a turn")
    func rollAndWrap() {
        #expect(LumenTiltAngle.angles(gravity: Self.gravity(pitch: 0.5, roll: 0.2)).x > 0.19)
        let lean = LumenTiltAngle.lean(from: SIMD2(0, 3.1), to: SIMD2(0, -3.1))
        #expect(abs(lean.y - (2 * Double.pi - 6.2)) < 1e-9)
    }
}

@Suite("Scroll sway of the light optics")
struct LumenScrollSwayTests {
    @Test("A scroll down is positive, a scroll up is negative, and the value has a limit")
    func direction() {
        var down = LumenScrollSway()
        var back = LumenScrollSway()
        for step in 0..<20 {
            down.move(to: Double(step) * 10, at: Double(step) / 60)
            back.move(to: Double(step) * -100, at: Double(step) / 60)
        }
        #expect(down.value(at: 19.0 / 60) > 0.3)
        #expect(back.value(at: 19.0 / 60) == -1)
    }

    @Test("The sway goes to zero after the scroll stops")
    func settles() {
        var sway = LumenScrollSway()
        for step in 0..<20 { sway.move(to: Double(step) * 10, at: Double(step) / 60) }
        #expect(abs(sway.value(at: 19.0 / 60 + 2)) < 0.001)
        #expect(LumenScrollSway().value(at: 5) == 0)
    }
}

@Suite("Text contrast of the light optics")
struct LumenOpticsContrastTests {
    private static let white = SIMD3<Double>(1, 1, 1)
    private static let black = SIMD4<Double>(0, 0, 0, 1)

    @Test("Black on white is 21 to 1, and a translucent ink has less contrast")
    func ratio() {
        #expect(abs(LumenOpticsContrast.ratio(ink: Self.black, on: Self.white) - 21) < 1e-9)
        let soft = LumenOpticsContrast.ratio(ink: SIMD4(0, 0, 0, 0.5), on: Self.white)
        #expect(soft < 21 && soft > 1)
    }

    @Test("The limit keeps the floor, and a little more tint breaks it")
    func limit() {
        let ink = SIMD4<Double>(0.235, 0.235, 0.263, 0.77)
        let tints = [SIMD3<Double>(0.5, 0.89, 0.82), SIMD3<Double>(0.56, 0.71, 1)]
        let grounds = [SIMD3<Double>(0.945, 0.949, 0.965)]
        let limit = LumenOpticsContrast.limit(inks: [ink], tints: tints, grounds: grounds)
        #expect(limit > 0 && limit < 1)
        #expect(LumenOpticsContrast.lowest(inks: [ink], tints: tints, alpha: limit, grounds: grounds) >= 4.5)
        #expect(LumenOpticsContrast.lowest(inks: [ink], tints: tints, alpha: limit + 0.01, grounds: grounds) < 4.5)
    }

    @Test("A veil that is too light for the ink leaves no room for a tint")
    func veil() {
        let ink = SIMD4<Double>(1, 0.56, 0.53, 1)
        let tints = [SIMD3<Double>(0.42, 0.29, 1)]
        let grounds = [SIMD3<Double>(0.03, 0.035, 0.05)]
        let open = LumenOpticsContrast.limit(inks: [ink], tints: tints, grounds: grounds)
        let veiled = LumenOpticsContrast.limit(
            inks: [ink], tints: tints, grounds: grounds, veil: (SIMD3(0.5, 0.5, 0.55), 0.6))
        #expect(open > 0)
        #expect(veiled == 0)
    }

    @Test("An ink that fails with no tint has the limit zero, and a strong ink has the limit one")
    func ends() {
        let weak = SIMD4<Double>(0.6, 0.6, 0.6, 1)
        #expect(LumenOpticsContrast.limit(inks: [weak], tints: [Self.white], grounds: [Self.white]) == 0)
        let pale = SIMD3<Double>(0.9, 0.9, 0.9)
        #expect(LumenOpticsContrast.limit(inks: [Self.black], tints: [pale], grounds: [Self.white]) == 1)
    }

    @Test("A gain makes a color lighter, and each channel stops at the white of the display")
    func gain() {
        let mint = SIMD3<Double>(0.5, 0.9, 0.8)
        #expect(LumenOpticsContrast.luminance(mint, gain: 1) == LumenOpticsContrast.luminance(mint))
        #expect(LumenOpticsContrast.luminance(mint, gain: 2) > LumenOpticsContrast.luminance(mint))
        #expect(LumenOpticsContrast.luminance(mint, gain: 100) == 1)
    }
}
