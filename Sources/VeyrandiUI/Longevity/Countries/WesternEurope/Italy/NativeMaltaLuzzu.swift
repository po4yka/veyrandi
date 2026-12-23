#if os(iOS)
    import SwiftUI

    extension NativeMaltaScene {
        static let city: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (104.0, 72.0, 18.0), (138.0, 68.0, 17.0), (170.0, 70.0, 18.0), (202.0, 64.0, 18.0), (121.0, 77.0, 19.0),
                (154.0, 79.0, 18.0), (186.0, 76.0, 18.0), (86.0, 84.0, 19.0), (205.0, 84.0, 16.0),
            ] {
                house(context, ink, CGRect(x: left, y: top, width: width, height: 108 - top))
            }
            bastion(context, ink)
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let index = Int(frame.minX), wall = index % 3 == 0 ? ink.pale : ink.westernEuropeSand
            context.westernEuropeTower(frame, light: wall, shade: wall.mix(with: ink.mid, by: 0.34))
            context.westernEuropeBars(ink.pale, [[frame.minX - 0.6, frame.minY - 0.8, frame.width + 1.2, 1.8]])
            let paint = [ink.leaf, ink.roof, ink.ridge][index % 3]
            for row in stride(from: frame.minY + 4, to: 90, by: 9.2) {
                context.westernEuropeBars(
                    ink.deep, [[frame.minX + 2, row, 2.2, 4.6], [frame.maxX - 4, row, 2.2, 4.6]])
                context.westernEuropeBars(paint, [[frame.midX - 2.9, row - 0.6, 5.8, 6]])
                context.westernEuropeBars(
                    ink.haze, [[frame.midX - 2, row + 0.4, 1.6, 2.4], [frame.midX + 0.5, row + 0.4, 1.6, 2.4]])
                context.westernEuropeBars(ink.stone, [[frame.midX - 2.4, row + 5.4, 4.8, 0.9]])
            }
        }

        static func bastion(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand.mix(with: ink.westernEuropeBrown, by: 0.14), dark = shade(ink)
            context.westernEuropeShapes([
                (wall, [(78, 98), (134, 98), (137, 118), (72, 118)]),
                (dark, [(134, 98), (150, 98), (152, 118), (137, 118)]),
                (wall, [(150, 100), (204, 100), (206, 118), (152, 118)]),
                (dark, [(204, 100), (220, 100), (220, 118), (206, 118)]),
            ])
            context.westernEuropeBars(ink.pale, [[77, 96.6, 57.6, 2], [150, 98.6, 54.4, 2], [74.6, 105, 60, 1]])
            context.westernEuropeBars(ink.pale, [[151, 107, 54, 1]])
            for left in [84.0, 97.0, 110.0, 123.0, 158.0, 171.0, 184.0, 197.0] {
                context.westernEuropeBars(dark, [[left, 111, 5, 1]])
            }
            context.westernEuropeTower(CGRect(x: 130, y: 90, width: 8, height: 10), light: wall, shade: dark)
            context.westernEuropeDome(
                CGRect(x: 129.6, y: 85.6, width: 8.8, height: 5), light: ink.pale, shade: ink.stone)
            context.westernEuropeBars(ink.deep, [[133, 92.6, 2, 3]])
            context.westernEuropeShape(ink.stone, [(64, 121), (72, 116.6), (220, 116.6), (220, 121)])
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.mid, [(12, 132), (26, 120), (220, 120), (220, 132)])
            context.westernEuropeWaves(
                ink.slope, [CGPoint(x: 96, y: 122.6), CGPoint(x: 140, y: 122.8), CGPoint(x: 186, y: 122.4)], width: 18)
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 28, y: 125.6), CGPoint(x: 118, y: 126.8), CGPoint(x: 164, y: 126)], width: 13)
            context.ground(ink)
        }

        static func luzzu(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 10 + 42 * travel, y: 125.8 + sin(travel * 15) * 0.7)
            let foam = 1 + 0.3 * sin(travel * 28)
            local.westernEuropeShapes([
                (ink.pale, [(-8 * foam, 2.2), (4, -1), (8, 2.4)]), (ink.pale, [(46, 2), (50, -3), (56 * foam, 2.4)]),
            ])
            local.rotate(by: .degrees(sin(travel * 11) * 1.6))
            local.westernEuropeBars(ink.westernEuropeBrown, [[24, -29, 1.3, 22]])
            local.westernEuropeShape(ink.pale, [(14, -14), (24, -14), (24, -8), (14, -8)])
            local.westernEuropeBars(ink.deep, [[15.6, -12.6, 2.8, 3], [20, -12.6, 2.8, 3]])
            local.westernEuropeBars(ink.leaf, [[12.6, -15.4, 13, 1.8]])
            local.westernEuropeLine(ink.westernEuropeTar, 0.7, [(24.6, -28.6), (47.6, -16)])
            planks(local, ink)
        }

        static func planks(_ local: GraphicsContext, _ ink: NativeCountryInk) {
            let hull: [(Double, Double)] = [
                (-1, -11), (8, -8), (22, -6.8), (36, -8.4), (49, -13.6), (47, -5), (42, 1), (34, 3), (12, 3), (3, 1),
                (0, -4),
            ]
            local.westernEuropeCurve(ink.mid.mix(with: ink.haze, by: 0.2), hull)
            var bands = local
            bands.clip(to: .westernEuropeCurve(hull))
            for (color, drop) in [(ink.accent, 0.0), (ink.pale, 2.2), (ink.roof, 3.4)] {
                bands.westernEuropeLine(
                    color, 2.2,
                    [(-2, -10.4 + drop), (8, -7.2 + drop), (22, -6 + drop), (36, -7.6 + drop), (50, -13 + drop)])
            }
            local.westernEuropeShape(ink.westernEuropeBrick, [(2.4, 0), (43, 0), (39, 3), (6, 3)])
            local.westernEuropeShapes([
                (ink.leaf, [(47, -5), (49, -20), (51.6, -20), (50.4, -8), (47.6, -2.6)]),
                (ink.leaf, [(-0.6, -4), (-3, -17), (-0.6, -17), (1.4, -5)]),
                (ink.accent, [(48.6, -21), (52, -21), (51.8, -19), (48.8, -19)]),
                (ink.accent, [(-3.2, -18), (-0.2, -18), (-0.4, -16.2), (-3, -16.2)]),
            ])
            local.westernEuropeCurve(ink.pale, [(39.6, -4.4), (42, -6.2), (45.4, -5.6), (43, -3.2)])
            local.disc(CGPoint(x: 42.8, y: -4.8), 1, ink.deep)
            local.westernEuropeLine(ink.deep, 0.9, [(39, -5.4), (42, -7.4), (46, -7)])
        }
    }
#endif
