import CoreGraphics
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

@Suite("Reach of the card light in a scroll view")
struct LumenOpticsReachTests {
    private let card = CGSize(width: 400, height: 300)
    private let viewport = CGRect(x: 0, y: 1000, width: 400, height: 800)

    @Test("A card in the viewport or at its edge draws the light")
    func aCardNearTheViewportDrawsTheLight() {
        #expect(LumenOpticsReach.draws(card, in: viewport.offsetBy(dx: 0, dy: -1200)))
        #expect(LumenOpticsReach.draws(card, in: viewport.offsetBy(dx: 0, dy: -690)))
        #expect(LumenOpticsReach.draws(card, in: nil))
    }

    @Test("A card that is far from the viewport draws no light")
    func aFarCardDrawsNoLight() {
        #expect(!LumenOpticsReach.draws(card, in: viewport))
        #expect(!LumenOpticsReach.draws(card, in: viewport.offsetBy(dx: 0, dy: -2000)))
    }

    @Test("The loop of a card starts before the card draws")
    func theLoopStartsBeforeTheCardDraws() {
        let ahead = viewport.offsetBy(dx: 0, dy: -500)
        #expect(!LumenOpticsReach.draws(card, in: ahead))
        #expect(LumenOpticsReach.draws(card, in: ahead, margin: LumenOpticsReach.lead))
        #expect(!LumenOpticsReach.draws(card, in: viewport, margin: LumenOpticsReach.lead))
    }
}

@Suite("Profile of the light optics along the page width")
struct LumenOpticsProfileTests {
    private let query = LumenOpticsProfile.Query(time: 12.5, seed: 7, offset: 2.59)

    @Test("Each row has seven values from 0 to 1, and the same query gives the same values")
    func valuesAreStableAndInRange() {
        let values = LumenOpticsProfile.values(query)
        #expect(values.count == LumenOpticsProfile.count * LumenOpticsProfile.width)
        #expect(values.allSatisfy { $0 >= 0 && $0 <= 1 })
        #expect(values == LumenOpticsProfile.values(query))
        #expect(values != LumenOpticsProfile.values(LumenOpticsProfile.Query(time: 12.5, seed: 8, offset: 2.59)))
    }

    @Test("The bend of the hem changes little between two rows, so a line between rows follows it")
    func theHemIsSmoothBetweenRows() {
        let values = LumenOpticsProfile.values(query)
        let width = LumenOpticsProfile.width
        let steps = (1..<LumenOpticsProfile.count).map { abs(values[$0 * width] - values[($0 - 1) * width]) }
        #expect((steps.max() ?? 1) < 0.08)
        #expect((steps.max() ?? 0) > 0)
    }

    @Test("The noise is the value of its cell at a corner, and the hash matches the shader for a known cell")
    func theNoiseMatchesItsCells() {
        let corner = LumenOpticsProfile.noise(SIMD2(3, -2), 41)
        #expect(corner == LumenOpticsProfile.hash(3, -2, 41))
        #expect(LumenOpticsProfile.pcg(0) == 129_708_002)
    }
}
