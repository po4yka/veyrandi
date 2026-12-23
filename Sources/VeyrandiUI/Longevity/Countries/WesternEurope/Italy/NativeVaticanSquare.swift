#if os(iOS)
    import SwiftUI

    extension NativeVaticanScene {
        static func orders(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for left in [-45.6, -33.4, -21.6, -10.6, 8.0, 19.0, 30.8, 43.0] {
                context.westernEuropeArches(ink.deep, [[axis + left - 0.6, 88, 3.8, 9]])
                context.westernEuropeBars(ink.deep, [[axis + left - 0.8, 103, 4.2, 14]])
                context.westernEuropeBars(ink.pale, [[axis + left - 1.4, 97.4, 5.4, 1.4]])
            }
            context.westernEuropeArches(ink.deep, [[axis - 2.4, 87.4, 4.8, 10]])
            context.westernEuropeBars(ink.deep, [[axis - 3, 102, 6, 15]])
            context.westernEuropeBars(ink.pale, [[axis - 4, 97.6, 8, 1.8]])
            for left in [-38.4, -26.8, -15.8, -6.6, 4.2, 13.4, 24.4, 36.0] {
                context.westernEuropeBars(
                    ink.pale,
                    [
                        [axis + left, 86, 2.6, 31], [axis + left - 0.7, 85.4, 4, 2.4],
                        [axis + left - 0.7, 115, 4, 2.4],
                    ])
                context.westernEuropeBars(ink.stone, [[axis + left + 1.8, 88, 0.8, 27]])
            }
            context.westernEuropeShapes([
                (ink.pale, [(axis - 18.4, 84.4), (axis, 75.4), (axis + 18.4, 84.4)]),
                (shade(ink), [(axis - 12.6, 83), (axis, 77), (axis + 12.6, 83)]),
            ])
            context.westernEuropeShapes([
                (ink.haze, [(axis - 52, 117), (axis + 52, 117), (axis + 58, 124), (axis - 58, 124)])
            ])
            for step in 0..<3 {
                context.westernEuropeBars(
                    ink.stone,
                    [[axis - 53 - Double(step) * 1.8, 118.6 + Double(step) * 2, 106 + Double(step) * 3.6, 0.8]])
            }
        }

        static func wings(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.pale, [(46, 95), (112, 99), (112, 103), (46, 100)]),
                (ink.mid, [(47, 100), (112, 103), (112, 122), (47, 126)]),
                (ink.stone, [(44, 126), (112, 121.6), (112, 123.4), (44, 129)]),
                (ink.mid, [(212, 103), (220, 103), (220, 118), (212, 118)]),
                (ink.stone, [(212, 118), (220, 118), (220, 124), (217, 124)]),
                (ink.pale, [(212, 98.6), (220, 98), (220, 103), (212, 103)]),
            ])
            context.westernEuropeBars(ink.pale, [[214.4, 103, 2.8, 14.4]])
            for index in 0..<11 {
                let left = 48 + Double(index) * 6, top = 100 + Double(index) * 0.27, foot = 126 - Double(index) * 0.4
                context.westernEuropeBars(ink.pale, [[left, top, 2.8, foot - top], [left - 0.5, foot - 1, 3.8, 1.2]])
                context.westernEuropeBars(ink.stone, [[left + 2, top, 0.8, foot - top]])
                context.westernEuropeBars(ink.pale, [[left + 0.4, 91.6 + Double(index) * 0.36, 1.8, 4]])
            }
        }

        static func portal(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.haze, [[43, 95, 17, 32]])
            context.westernEuropeArches(ink.mid, [[48.4, 106, 6, 21]])
            context.westernEuropeBars(
                ink.pale, [[41.6, 94, 20, 2.6], [43, 97, 2.4, 29], [57.6, 97, 2.4, 29], [42, 126, 19, 1.8]])
            context.westernEuropeShapes([
                (ink.pale, [(41.6, 94.4), (51.6, 87.4), (61.6, 94.4)]),
                (ink.stone, [(46, 93.2), (51.6, 89.2), (57.2, 93.2)]),
            ])
        }

        static let square: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.haze, [(18, 132), (44, 125.6), (104, 123.6), (220, 123.6), (220, 132)]),
                (ink.stone, [(60, 132), (88, 126), (94, 126), (72, 132)]),
                (ink.stone, [(150, 132), (156, 124), (168, 124), (176, 132)]),
                (ink.stone, [(204, 132), (196, 126), (201, 126), (214, 132)]),
            ])
            portal(context, ink)
            context.westernEuropeBars(ink.stone, [[82, 124.6, 20, 3], [85, 119.6, 14, 5]])
            context.westernEuropeBars(ink.pale, [[82, 124.6, 12, 3], [85, 119.6, 8.6, 5], [84, 118.6, 16, 1.4]])
            context.westernEuropeShapes([
                (ink.westernEuropeBrick, [(88.2, 118.6), (89.4, 60), (92, 55), (92, 118.6)]),
                (ink.westernEuropeTar, [(92, 118.6), (92, 55), (94.6, 60), (95.8, 118.6)]),
            ])
            context.westernEuropeBars(ink.accent, [[91.5, 47.4, 1, 8], [89.8, 49.4, 4.4, 0.9]])
            context.disc(CGPoint(x: 92, y: 54.6), 1.4, ink.accent)
            context.ground(ink)
        }

        static func doves(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, spot) in [(68.0, 42.0, 0.95), (60.0, 64.0, 0.72), (73.0, 76.0, 0.56)].enumerated() {
                var local = context
                let early = Double(index) * 0.5
                local.translateBy(
                    x: spot.0 - 40 * (1 - travel), y: spot.1 + 12 * (1 - travel) + sin(travel * 8 + early) * 1.6)
                local.scaleBy(x: spot.2, y: spot.2)
                dove(local, ink, flap: cos((travel - 1) * 7 * .pi + early))
            }
        }

        static func dove(_ local: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            let lift = 0.6 + 0.4 * flap
            local.westernEuropeCurve(
                ink.slope,
                [
                    (4, -1), (9, -7 * lift), (8.4, -14 * lift), (5, -20 * lift), (2.4, -13 * lift), (-2, -7 * lift),
                    (-3, -1),
                ])
            local.westernEuropeShape(ink.stone, [(-6, -1), (-16, -3.4), (-17.4, 0), (-16, 3), (-6, 1.6)])
            local.westernEuropeCurve(ink.haze, [(-8, 0), (-3, -3), (4, -3.6), (9, -3), (10, 0), (5, 3), (-3, 3)])
            local.disc(CGPoint(x: 9.6, y: -2.6), 2.8, ink.haze)
            local.westernEuropeShape(ink.accent, [(12, -3), (15.2, -1.6), (11.8, -1.2)])
            local.disc(CGPoint(x: 10.4, y: -3.2), 0.6, ink.deep)
            local.westernEuropeShape(
                ink.pale,
                [
                    (5, 0), (5.4, -7 * lift), (1, -14 * lift), (-8, -21 * lift), (-7.6, -18 * lift),
                    (-10, -17.4 * lift),
                    (-8.8, -14.4 * lift), (-10.8, -13 * lift), (-8.8, -10.6 * lift), (-9.6, -8.6 * lift),
                    (-7, -5.4 * lift),
                    (-5, 0),
                ])
            local.westernEuropeShape(
                ink.haze, [(4, 0), (4, -6 * lift), (-0.4, -11 * lift), (-3.4, -5 * lift), (-3.6, 0)])
        }
    }
#endif
