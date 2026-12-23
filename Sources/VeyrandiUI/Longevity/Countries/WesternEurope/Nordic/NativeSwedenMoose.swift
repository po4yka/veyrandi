#if os(iOS)
    import SwiftUI

    extension NativeSwedenScene {
        static func annex(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(
                CGRect(x: 194, y: 104, width: 18, height: 16), light: ink.roof, shade: ink.westernEuropeBrick)
            context.westernEuropeShapes([
                (ink.ridge, [(192, 105), (196, 95), (210, 95), (214, 105)]),
                (ink.deep, [(206, 95), (210, 95), (214, 105), (206, 105)]),
            ])
            context.westernEuropeBars(ink.pale, [[211, 105, 1.2, 15], [199, 109, 5.4, 6.4]])
            context.westernEuropeBars(ink.deep, [[200, 110, 1.4, 4.4], [202, 110, 1.4, 4.4]])
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.westernEuropeBrick, [[186, 79, 5, 12]])
            context.westernEuropeBars(ink.pale, [[185.2, 78, 6.6, 1.8]])
            context.westernEuropeShapes([
                (ink.westernEuropeBrick, [(173, 97), (198, 97), (198, 120), (173, 120)]),
                (ink.roof, [(154, 98), (163.5, 84), (173, 98), (173, 120), (154, 120)]),
                (ink.ridge, [(163.5, 82), (194, 82), (201, 98), (174.4, 98)]),
                (ink.deep, [(186, 82), (194, 82), (201, 98), (189, 98)]),
                (ink.pale, [(151.6, 98.6), (163.5, 81.4), (175.4, 98.6), (173, 98.6), (163.5, 85), (154, 98.6)]),
            ])
            context.westernEuropeBars(ink.stone, [[153, 118.4, 46, 2.4]])
            context.westernEuropeBars(
                ink.pale, [[154, 98, 1.3, 21], [172.2, 98, 1.6, 21], [196.8, 98, 1.3, 21], [161, 90, 5, 5.4]])
            context.westernEuropeBars(ink.deep, [[162, 91, 1.2, 3.4], [163.9, 91, 1.2, 3.4]])
            for left in [160.0, 176.4] {
                context.westernEuropeBars(ink.pale, [[left - 1, 102.4, 8, 9.6]])
                context.westernEuropeBars(
                    ink.deep,
                    [
                        [left, 103.4, 2.6, 3.4], [left + 3.4, 103.4, 2.6, 3.4], [left, 107.6, 2.6, 3.4],
                        [left + 3.4, 107.6, 2.6, 3.4],
                    ])
            }
        }

        static func porch(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(
                ink.pale, [[186.4, 101, 9.4, 1.4], [186.8, 101, 1.2, 18], [194.4, 101, 1.2, 18]])
            context.westernEuropeShape(ink.ridge, [(184.6, 101.4), (191, 95.4), (197.4, 101.4)])
            context.westernEuropeBars(ink.leaf, [[189, 105, 4.4, 14]])
            context.westernEuropeBars(ink.pale, [[190, 106.4, 2.4, 3]])
        }

        static let meadow: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.westernEuropeForest, [(120, 132), (150, 126), (186, 124), (220, 122.6), (220, 132)])
            for index in 0..<11 {
                let left = 132 + Double(index) * 9
                context.westernEuropeLine(ink.stone, 1, [(left - 5, 128.6), (left + 7, 119.4)])
            }
            for index in 0..<8 {
                context.westernEuropeLine(
                    ink.haze, 1.1, [(134 + Double(index) * 12, 129), (134 + Double(index) * 12, 118)])
            }
            for left in [40.0, 58.0, 96.0, 110.0] {
                context.westernEuropeShape(
                    ink.westernEuropeForest,
                    [(left, 129.6), (left - 1.4, 124.4), (left + 1, 127.4), (left + 2.4, 122.6), (left + 3.8, 129.6)])
            }
            context.ground(ink)
        }

        static func moose(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let walked = 58 * travel, nod = sin(walked * 0.6) * 0.7
            local.translateBy(x: 32 + walked, y: 129)
            let coat = ink.westernEuropeTar, far = ink.westernEuropeTar.mix(with: ink.deep, by: 0.5)
            for (left, phase, knee) in [(9.0, 0.52, -1.7), (27.0, 0.78, 1.0)] {
                let leg = NativeWesternEuropeLeg(
                    hip: CGPoint(x: left, y: -17), phase: phase, knee: knee, width: 2.2, cycle: 21, lift: 4)
                local.westernEuropeLeg(leg, walked: walked, far, hoof: ink.deep)
            }
            local.westernEuropeCurve(
                coat,
                [
                    (3, -24), (8, -27.4), (16, -27.6), (23, -32), (29, -32.4), (33, -27), (33, -20), (28, -15.6),
                    (18, -15.4), (9, -16.6), (3.4, -19),
                ])
            local.westernEuropeCurve(
                ink.westernEuropeTar.mix(with: ink.westernEuropeBrown, by: 0.4),
                [(5, -25), (15, -27), (24, -31), (28, -31.4), (24, -26), (14, -23.6), (5.4, -22.4)])
            for (left, phase, knee) in [(6.4, 0.0, -1.7), (29.4, 0.26, 1.0)] {
                let leg = NativeWesternEuropeLeg(
                    hip: CGPoint(x: left, y: -18), phase: phase, knee: knee, width: 2.4, cycle: 21, lift: 4)
                local.westernEuropeLeg(leg, walked: walked, coat, hoof: ink.deep)
            }
            head(local, ink, nod: nod)
        }

        static func head(_ context: GraphicsContext, _ ink: NativeCountryInk, nod: Double) {
            var local = context
            local.translateBy(x: 33, y: -27 + nod)
            let coat = ink.westernEuropeTar, horn = ink.westernEuropeSand
            local.westernEuropeCurve(
                horn.mix(with: ink.mid, by: 0.4),
                [(4, -7), (8, -10), (13, -10.6), (16.4, -14), (14.6, -8.6), (10, -6), (5, -5)])
            local.westernEuropeCurve(coat, [(-6, -4.6), (0, -6.6), (5, -7), (7, -2), (2, 3), (-4, 6)])
            local.westernEuropeCurve(
                coat, [(3, -7.4), (7.4, -7.4), (11, -3.4), (15.6, 1.4), (16.4, 4.6), (13, 5.6), (9.4, 3.2), (4.6, 0)])
            local.westernEuropeCurve(coat, [(5, 0), (8, 2.4), (6.6, 7.6), (4.8, 6)])
            local.westernEuropeShape(coat, [(3.4, -6), (-1.4, -9.4), (0.6, -4.6)])
            local.westernEuropeCurve(
                horn,
                [
                    (4.6, -7), (3.4, -10.4), (-2, -12.4), (-6.4, -11.6), (-9, -14.4), (-7.4, -17), (-5, -15.4),
                    (-4, -18.4),
                    (-1.6, -16.4), (0.6, -19), (2, -15.6), (4.6, -16.4), (5.4, -12), (6.6, -8),
                ])
            local.disc(CGPoint(x: 8, y: -4), 0.7, ink.westernEuropeSand)
            local.disc(CGPoint(x: 14.6, y: 2.6), 0.6, ink.deep)
        }
    }
#endif
