#if os(iOS)
    import SwiftUI

    extension NativeSwitzerlandScene {
        static let rise = 0.115

        static func chalet(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wood = ink.westernEuropeBrown, dark = ink.westernEuropeTar
            context.westernEuropeBars(dark, [[181, 86, 4, 8]])
            context.westernEuropeShapes([
                (ink.pale, [(148, 102), (180, 102), (180, 114), (148, 114)]),
                (ink.stone, [(180, 102), (190, 102), (190, 114), (180, 114)]),
                (wood, [(148, 103), (148, 95), (164, 85), (180, 95), (180, 103)]),
                (dark, [(180, 95), (190, 95), (190, 103), (180, 103)]),
                (ink.ridge, [(164, 82), (177, 82), (195, 96), (182, 96)]),
                (ink.haze, [(143, 97), (164, 82), (184, 97), (180, 97), (164, 85.6), (147, 97)]),
            ])
            for left in [152.0, 161.6, 171.0] {
                context.westernEuropeBars(ink.pale, [[left - 0.8, 94.2, 6, 5]])
                context.westernEuropeBars(ink.deep, [[left, 95, 1.9, 3.6], [left + 2.5, 95, 1.9, 3.6]])
            }
            context.westernEuropeBars(
                ink.deep, [[162, 88.4, 4, 3.4], [152, 105, 4, 4.4], [172, 105, 4, 4.4], [183, 105, 3.6, 4.4]])
            context.westernEuropeBars(dark, [[146, 100.6, 36, 2.6]])
            context.westernEuropeDiscs(
                ink.roof,
                [[150, 100.4, 1.5], [154, 100, 1.6], [163, 100.2, 1.6], [168, 100, 1.5], [178, 100.4, 1.5]])
            context.westernEuropeArches(ink.westernEuropeBrick, [[161, 104.6, 5.6, 9.4]])
        }

        static func rail(_ left: Double) -> Double { 128.4 - (left - 8) * rise }

        static let track: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.westernEuropeMeadow, [(2, 132), (8, rail(8) + 1.6), (220, rail(220) + 1.6), (220, 132)]),
                (ink.leaf, [(70, 132), (110, 124), (150, 121), (190, 114), (220, 112), (220, 132)]),
                (ink.stone, [(5, rail(5)), (220, rail(220)), (220, rail(220) + 3), (12, rail(12) + 3)]),
            ])
            context.westernEuropeLine(ink.ridge, 1.2, [(6, rail(6)), (220, rail(220))])
            for index in 0..<26 {
                let left = 12 + Double(index) * 8.2
                context.westernEuropeBars(ink.westernEuropeBrown, [[left, rail(left) + 0.8, 3, 1.3]])
            }
            for left in [30.0, 80.0, 136.0, 198.0] {
                let base = rail(left)
                context.westernEuropeBars(ink.westernEuropeTar, [[left, base - 27, 1.3, 28]])
                context.westernEuropeLine(ink.westernEuropeTar, 0.9, [(left, base - 24.8), (left - 7, base - 23.4)])
            }
            context.westernEuropeLine(ink.mid, 0.8, [(20, rail(20) - 23), (220, rail(220) - 23)])
            for (left, base) in [(92.0, 126.6), (134.0, 127.4), (146.0, 124.8), (188.0, 124.0), (204.0, 127.0)] {
                context.westernEuropeDiscs(ink.pale, [[left, base, 1.2], [left + 4, base + 1.4, 1.2]])
                context.westernEuropeDiscs(ink.accent, [[left + 8, base - 0.4, 1.2]])
            }
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let distance = 47 * travel * (2 - travel)
            local.translateBy(x: 10 + distance, y: rail(10 + distance) - 0.4)
            local.rotate(by: .radians(-atan(rise)))
            local.westernEuropeLine(ink.deep, 1, [(20, -17.4), (15.4, -20), (19.6, -22.8)])
            local.westernEuropeBars(ink.deep, [[16, -23.2, 7, 0.9], [13, -17.4, 11, 1.2]])
            local.westernEuropeBars(ink.deep, [[3, -3.6, 39, 2]])
            for wheel in [7.0, 13.0, 32.0, 38.0] {
                local.westernEuropeWheel(
                    CGPoint(x: wheel, y: -2.2), radius: 2.2, turn: distance / 2.2, tyre: ink.deep, spoke: ink.slope)
            }
            local.westernEuropeShapes([
                (ink.roof, [(1.6, -15.6), (43, -15.6), (45.4, -8), (45, -3.4), (0, -3.4), (0, -9)]),
                (ink.westernEuropeBrick, [(0, -5), (45.2, -5), (45, -3.4), (0, -3.4)]),
                (ink.haze, [(2.4, -17), (41.6, -17), (43, -15.4), (1.6, -15.4)]),
                (ink.deep, [(41, -14.2), (42.6, -14.2), (44.4, -8.6), (41, -8.6)]),
            ])
            for index in 0..<5 { local.westernEuropeBars(ink.deep, [[2.4 + Double(index) * 7.7, -14.2, 5, 5.6]]) }
            for left in [8.0, 31.0] {
                local.westernEuropeBars(ink.pale, [[left, -14.4, 0.9, 10.6]])
            }
            local.westernEuropeBars(ink.pale, [[0, -7.6, 45.2, 1]])
            local.disc(CGPoint(x: 44.2, y: -6), 0.9, ink.accent)
        }
    }
#endif
