#if os(iOS)
    import SwiftUI

    enum NativeCzechiaScene {
        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)

            brush.land(ink.slope, [(88, 116), (102, 96), (122, 82), (150, 76), (190, 75), (221, 76)])
            cathedral(brush)
            brush.block(ink.pale, 112, 58, 112, 20)
            brush.panes(CGRect(x: 115, y: 61, width: 104, height: 12), columns: 22, rows: 2, ink.mid)
            brush.box(ink.stone, 112, 66.4, 110, 0.9)
            brush.tiles(ink.roof, CGRect(x: 112, y: 50.6, width: 34, height: 7.4), inset: 5)
            brush.tiles(ink.roof, CGRect(x: 150, y: 51.6, width: 74, height: 6.4), inset: 4)
            for (center, wide, tall) in [
                (106.0, 13.0, 15.0), (118, 16, 14), (133, 15, 12), (149, 18, 14), (190, 18, 13), (207, 17, 14),
                (219, 15, 13),
            ] { brush.tree(center, 92, wide, tall, brush.dim(ink.leaf, 0.12)) }
            brush.land(brush.dim(ink.leaf, 0.12), [(98, 116), (110, 93), (134, 87), (170, 86), (221, 87)])
        }

        private static func cathedral(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wall = ink.stone
            brush.shape(ink.ridge, [(148, 40), (152, 26), (195, 26), (201, 40)])
            for left in stride(from: 153.0, to: 194, by: 7) {
                brush.line(ink.mid, 0.8, [(left, 38.6), (left + 3.5, 28), (left + 7, 38.6)])
            }
            brush.box(wall, 146, 40, 54, 20)
            for index in 0..<8 {
                let left = 150 + Double(index) * 6.4
                brush.arch(ink.deep, left + 3, 57, 2.6, 14)
                brush.box(ink.pale, left - 1.2, 38, 1.9, 22)
                brush.cone(ink.pale, left - 0.2, 38, 3, 6)
            }
            for center in [118.6, 128.4] {
                brush.block(wall, center - 3.8, 34, 7.6, 26)
                brush.panes(CGRect(x: center - 2, y: 37, width: 4, height: 12), columns: 2, rows: 1, arched: true)
                brush.cone(ink.ridge, center, 34.4, 8.6, 24)
                for side in [-3.4, 3.4] { brush.cone(ink.ridge, center + side, 35, 2.4, 8) }
            }
            brush.box(wall, 122, 44, 4, 16)
            brush.block(ink.pale, 134.4, 28, 11.6, 32)
            brush.panes(CGRect(x: 136.6, y: 32, width: 6.6, height: 12), columns: 2, rows: 1, arched: true)
            brush.oval(ink.accent, 138.2, 45.4, 4, 4)
            brush.box(ink.stone, 133.4, 27, 13.6, 1.8)
            brush.context.dome(140.2, base: 27, width: 12.4, height: 8, ink.leaf)
            brush.shape(brush.shade(ink.leaf), [(142, 27), (142, 19.8), (145, 22.6), (146.4, 27)])
            brush.box(ink.pale, 138.2, 15.4, 4, 4)
            brush.onion(ink.leaf, 140.2, 15.6, 7, 9)
        }

        static let town: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.pale, 163, 74, 21, 24)
            brush.panes(CGRect(x: 165.4, y: 77, width: 16, height: 9), columns: 5, rows: 1, arched: true)
            brush.box(ink.stone, 161.6, 72.6, 23.8, 1.8)
            context.dome(173.5, base: 72.6, width: 23, height: 15, ink.leaf)
            brush.shape(brush.shade(ink.leaf), [(177.6, 72.6), (178, 59.4), (183, 64), (185, 72.6)])
            brush.block(ink.pale, 171.2, 53.4, 4.6, 5)
            brush.cone(ink.leaf, 173.5, 53.6, 6.4, 6)
            brush.block(ink.pale, 190, 66, 8, 30)
            brush.panes(CGRect(x: 192, y: 69, width: 4, height: 6), columns: 2, rows: 1, arched: true)
            brush.box(ink.stone, 189, 64.8, 10, 1.6)
            brush.onion(ink.leaf, 194, 65, 10, 13)
            brush.house(CGRect(x: 100, y: 86, width: 22, height: 14), roof: 8, columns: 4, rows: 1)
            brush.house(CGRect(x: 126, y: 82, width: 21, height: 17), roof: 9, columns: 4, rows: 2, brush.sand)
            brush.house(CGRect(x: 150, y: 88, width: 19, height: 11), roof: 7, columns: 3, rows: 1)
            brush.house(CGRect(x: 176, y: 87, width: 20, height: 12), roof: 8, columns: 4, rows: 1, brush.sand)
            brush.house(CGRect(x: 200, y: 83, width: 24, height: 16), roof: 9, columns: 4, rows: 2)
            brush.tree(149, 100, 10, 15)
            brush.tree(198, 100, 10, 14)
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), sand = brush.sand
            context.water(top: 113, from: 10, ink)
            tower(brush)
            brush.shape(sand, [(42, 114), (50, 101), (221, 101), (221, 114)])
            for index in 0..<5 {
                let center = 74 + Double(index) * 34
                brush.arch(brush.dim(sand, 0.5), center, 115, 26, 11.6)
                brush.arch(ink.mid, center + 1.6, 115, 22.8, 9.8)
                brush.shape(brush.lit(sand, 0.3), [(center + 13.4, 115.6), (center + 17, 103.6), (center + 17, 115.6)])
                brush.shape(brush.dim(sand, 0.3), [(center + 20.6, 115.6), (center + 17, 103.6), (center + 17, 115.6)])
            }
            brush.box(brush.lit(sand, 0.4), 47, 97.6, 174, 1.6)
            brush.box(sand, 48.4, 99.2, 173, 2.4)
            brush.box(brush.dim(sand, 0.3), 48, 101.6, 173, 0.9)
            for center in [108.0, 142, 176, 210] { lamp(brush, center + 5) }
            brush.ripples([(126, 121, 15), (168, 124, 18), (198, 119.6, 13), (60, 119, 10)])
            context.ground(ink)
        }

        private static func lamp(_ brush: NativeEasternEuropeBrush, _ center: Double) {
            brush.line(brush.ink.deep, 1, [(center, 98), (center, 88)])
            brush.shape(
                brush.ink.accent, [(center - 1.7, 84.4), (center + 1.7, 84.4), (center + 1, 88), (center - 1, 88)])
            brush.shape(brush.ink.deep, [(center - 2.2, 84.6), (center, 82.4), (center + 2.2, 84.6)])
        }

        private static func tower(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, stone = brush.dim(brush.sand, 0.44), light = brush.dim(brush.sand, 0.12)
            brush.block(stone, 58, 48, 32, 50)
            for left in [58.0, 86.8] { brush.box(light, left, 48, 3.2, 50) }
            brush.ogee(light, 74, 98, 19, 25)
            brush.ogee(ink.deep, 74, 98, 15.4, 22.4)
            brush.ogee(ink.mid, 75.4, 98, 11, 18)
            for index in 0..<6 { brush.box(light, 62.6 + Double(index) * 4, 68.8, 2.4, 2.4) }
            brush.box(light, 57, 65.8, 34, 1.5)
            for center in [66.4, 74.0, 81.6] {
                brush.ogee(light, center, 64.4, 6, 12)
                brush.ogee(ink.deep, center, 64.4, 3.6, 9.6)
            }
            brush.box(light, 56.4, 46.4, 35.2, 2)
            brush.merlons(light, 57, 46.6, 34, count: 8)
            brush.shape(ink.ridge, [(61, 45), (68, 23), (80, 23), (87, 45)])
            brush.shape(brush.shade(ink.ridge), [(79, 45), (76.6, 23), (80, 23), (87, 45)])
            brush.box(light, 71.8, 34, 4.4, 5)
            brush.box(ink.deep, 72.8, 35.4, 2.4, 3.6)
            brush.cone(ink.deep, 74, 34.2, 6.4, 5)
            for center in [59.4, 88.6] {
                brush.block(stone, center - 2.8, 36, 5.6, 11)
                brush.box(ink.deep, center - 1.6, 39, 1.4, 4)
                brush.cone(ink.ridge, center, 36.4, 7.6, 15)
                brush.line(ink.accent, 0.9, [(center, 21.6), (center, 18.6)])
            }
            for center in [69.0, 79] { brush.line(ink.accent, 0.9, [(center, 23), (center, 18.4)]) }
        }

        static func swans(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (gap, scale, lag) in [(0.0, 0.86, 1.4), (22, 1, 0)] {
                let bob = sin(travel * 20 + lag) * 0.5
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(38 + gap + 52 * travel, 126.4 + bob - (1 - scale) * 6, scale: scale)
                brush.wake(-20, -1.4, 12, travel * 20 + lag)
                swan(brush, sin(travel * 20 + lag))
            }
        }

        private static func swan(_ brush: NativeEasternEuropeBrush, _ nod: Double) {
            let ink = brush.ink
            brush.shape(brush.shade(ink.accent), [(-3, 0), (-6 - nod * 2, 1.4), (-2, 1)])
            brush.thread(
                ink.pale, 2, [(4, -2.2), (6.4, -4.4), (5, -7.2), (5.8 + nod * 0.3, -9.6), (7.6 + nod * 0.4, -10)])
            brush.blob(
                ink.pale,
                [(-7.4, -1), (-10, -5.6), (-6, -4.8), (-2, -6.4), (3, -5.6), (7, -2.6), (5.4, 0.4), (0, 1), (-5, 0.8)])
            brush.blob(ink.stone, [(-7, -3.8), (-1, -5.4), (3.4, -3.4), (0.4, -1.2), (-4, -1.4)])
            brush.line(ink.pale, 0.8, [(-5, -3), (0.4, -3.4)])
            brush.oval(ink.pale, 5.8 + nod * 0.4, -11.4, 3.8, 3)
            brush.shape(ink.accent, [(9.2 + nod * 0.4, -10.8), (12.6 + nod * 0.4, -9), (9.2 + nod * 0.4, -8.9)])
            brush.oval(ink.deep, 8 + nod * 0.4, -10.8, 1.2, 1.2)
        }
    }
#endif
