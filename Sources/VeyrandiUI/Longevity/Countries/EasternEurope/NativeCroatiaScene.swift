#if os(iOS)
    import SwiftUI

    enum NativeCroatiaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.slope, [(64, 122), (88, 96), (114, 70), (148, 46), (178, 34), (204, 32), (221, 38)])
            for (start, middle, end) in [
                ((150.0, 45.0), (146.0, 62.0), (130.0, 84.0)), ((186, 33), (184, 52), (168, 74)),
            ] {
                brush.shape(
                    brush.dim(ink.slope, 0.14),
                    [
                        start, (start.0 + 16, start.1 + 8), (middle.0 + 14, middle.1 + 8), (end.0 + 12, end.1 + 8), end,
                        middle,
                    ])
            }
            for (left, base, wide) in [
                (136.0, 56.0, 9.0), (148, 48, 8), (166, 44, 10), (172, 58, 9), (160, 38, 7), (208, 46, 9),
            ] {
                brush.shrub(left, base, wide, 3.4, ink.leaf.mix(with: ink.slope, by: 0.45))
            }
        }

        static let town: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.pale, 121, 50, 9, 50)
            brush.panes(CGRect(x: 123, y: 54, width: 5, height: 7), columns: 2, rows: 1, arched: true)
            brush.box(ink.stone, 119.8, 63.6, 11.4, 1.6)
            brush.box(ink.stone, 119.8, 48.8, 11.4, 1.8)
            brush.block(ink.pale, 122.6, 42.6, 5.8, 6.4)
            brush.arch(ink.deep, 125, 49, 2.4, 4.8)
            context.dome(125.5, base: 42.8, width: 7.6, height: 5.6, ink.mid)
            brush.line(ink.accent, 0.9, [(125.5, 36.6), (125.5, 33.6)])
            for frame in [
                CGRect(x: 100, y: 78, width: 19, height: 14), CGRect(x: 133, y: 70, width: 17, height: 14),

            ] { brush.house(frame, roof: 7, columns: 3, rows: 1) }
            cathedral(brush)
            for frame in [
                CGRect(x: 86, y: 87, width: 20, height: 14), CGRect(x: 111, y: 84, width: 20, height: 16),
                CGRect(x: 136, y: 85, width: 19, height: 15), CGRect(x: 158, y: 82, width: 21, height: 16),
            ] { brush.house(frame, roof: 7.4, columns: 3, rows: 1) }
        }

        private static func cathedral(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.block(ink.pale, 152, 64, 19, 24)
            brush.panes(CGRect(x: 154, y: 66.6, width: 14.6, height: 9), columns: 4, rows: 1, arched: true)
            brush.box(ink.stone, 150.6, 62.6, 21.8, 1.8)
            brush.context.dome(161.5, base: 62.6, width: 20, height: 14.4, ink.mid)
            brush.shape(brush.shade(ink.mid), [(165, 62.6), (165.4, 50), (169.6, 54.6), (171.4, 62.6)])
            brush.thread(ink.slope, 0.9, [(156, 62), (157, 54), (160.6, 49)])
            brush.block(ink.pale, 159.4, 44.6, 4.2, 4.4)
            brush.context.dome(161.5, base: 44.8, width: 5.6, height: 3.6, ink.mid)
        }

        static let walls: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), wall = brush.sand
            brush.shape(wall, [(82, 124), (86, 101), (176, 96), (176, 124)])
            brush.shape(brush.dim(wall, 0.24), [(82.6, 124), (84.4, 114), (176, 111), (176, 124)])
            brush.shape(brush.lit(wall, 0.5), [(86, 101), (176, 96), (176, 98.4), (86, 103.4)])
            for index in 0..<11 {
                brush.box(wall, 90 + Double(index) * 8, 98 - Double(index) * 0.44, 4.4, 4)
            }
            for (left, top) in [(112.0, 106.0), (126, 105), (140, 104), (154, 103)] {
                brush.box(ink.deep, left, top, 1.8, 4.4)
            }
            harbour(brush)
            minceta(brush)
            for (left, wide, tall) in [(50.0, 20.0, 5.0), (76, 26, 6), (110, 30, 5), (146, 34, 7), (186, 38, 6)] {
                brush.boulder(ink.mid.mix(with: ink.stone, by: 0.5), left, 122.4, wide, tall)
            }
            brush.spindle(168, 119.4, 6.6, 24)
            brush.shrub(172, 120, 13, 6)
            context.water(top: 121, from: 8, ink)
            brush.ripples([(104, 125.6, 15), (146, 124.4, 18), (190, 125.6, 16)])
            context.ground(ink)
        }

        private static func harbour(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wall = brush.sand
            brush.drum(wall, (76, 122), 34, 32, top: 0.86)
            brush.band(brush.dim(wall, 0.24), (76, 108.6), 32, 1.4)
            brush.band(brush.lit(wall, 0.5), (76, 89.4), 31, 2.6)
            brush.crown(wall, 76, 88.6, 31, count: 6)
            for left in [66.0, 74.6, 83.4] { brush.box(ink.deep, left, 95.4, 2.4, 4) }
        }

        private static func minceta(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wall = brush.sand
            brush.drum(wall, (196, 121), 46, 56, top: 0.92)
            for top in [78.0, 90, 102] { brush.band(brush.dim(wall, 0.2), (196, top), 42.6 + (top - 66) * 0.07, 1.2) }
            brush.corbels(196, 64.6, 43, count: 11)
            brush.band(brush.lit(wall, 0.4), (196, 59.6), 47, 5.2, sag: -1)
            brush.crown(wall, 196, 58.6, 47, count: 9)
            for (left, top) in [(182.0, 70.0), (194, 69), (206, 70), (186, 84), (201, 84)] {
                brush.box(ink.deep, left, top, 2.2, 5.4)
            }
            brush.drum(wall, (196, 58), 22, 24)
            brush.band(brush.dim(wall, 0.2), (196, 47), 22, 1.2)
            brush.corbels(196, 36.4, 21, count: 6)
            brush.band(brush.lit(wall, 0.4), (196, 32), 25, 4.6, sag: -0.8)
            brush.crown(wall, 196, 31, 25, count: 6)
            brush.box(ink.deep, 191, 40, 2.2, 5)
        }

        static func sail(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 30 + 62 * travel, roll = sin(travel * 13) * 2.6
            let place = NativeEasternEuropeBrush(context, ink).moved(left, 127 + sin(travel * 13 + 1) * 0.5)
            place.wake(-12, -2.4, 13, travel * 20)
            let brush = place.turned(roll, (14, 0))
            brush.line(ink.ridge, 0.9, [(24, -6), (36, -9)])
            brush.line(ink.deep, 1.3, [(15, -4), (13.4, -33)])
            brush.shape(brush.lit(ink.accent, 0.42), [(35, -8.8), (14, -31), (18.4, -9)])
            brush.shape(ink.accent, [(19.6, -8), (6.6, -40), (-2, -9.4), (8, -7.6)])
            brush.shape(brush.shade(ink.accent), [(6.6, -40), (-2, -9.4), (3, -8.4)])
            for part in [0.34, 0.62] {
                brush.line(
                    brush.dim(ink.accent, 0.34), 0.7,
                    [(6.6 - 7 * part, -40 + 30 * part), (6.6 + 12 * part, -40 + 31 * part)])
            }
            brush.line(ink.deep, 1.1, [(20.6, -5.4), (6, -41.6)])
            brush.blob(ink.deep, [(-1.4, -7.4), (6, -5), (18, -5), (29, -8.6), (27, -1), (21, 1.4), (5, 1.4), (0, -1)])
            brush.thread(ink.pale, 0.9, [(1, -3.7), (8, -2.6), (18, -2.6), (26, -4.6)])
            brush.thread(ink.roof, 0.9, [(1.4, -2.4), (8, -1.4), (18, -1.4), (25.6, -3.2)])
            place.shape(ink.pale, [(22, 1), (26, -1.4 + sin(travel * 20) * 0.6), (30, 1)])
        }
    }
#endif
