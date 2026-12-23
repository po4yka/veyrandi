#if os(iOS)
    import SwiftUI

    enum NativeBosniaScene {
        private static func river(_ ink: NativeCountryInk) -> Color { ink.mid.mix(with: ink.leaf, by: 0.4) }

        static let hills: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.haze, [(44, 122), (74, 84), (104, 54), (134, 40), (166, 30), (198, 34), (221, 42)])
            brush.land(ink.slope, [(56, 122), (92, 92), (128, 78), (160, 60), (190, 54), (221, 58)])
            brush.land(brush.dim(ink.slope, 0.16), [(100, 122), (140, 92), (176, 78), (221, 74)])
            mosque(brush)
            for (left, top) in [(98.0, 90.0), (122, 86), (142, 92)] {
                brush.house(CGRect(x: left, y: top, width: 18, height: 26), roof: 7, columns: 3, rows: 2)
            }
            brush.tree(93, 114, 11, 18)
            brush.tree(119, 114, 11, 16)
            brush.tree(142, 114, 10, 15)
            brush.box(river(ink), 78, 110, 90, 14)
        }

        private static func mosque(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.drum(ink.pale, (204, 84), 7, 48, top: 0.86)
            brush.box(ink.stone, 199.4, 50, 9.2, 2)
            brush.corbels(204, 52, 8, count: 4)
            brush.box(ink.pale, 202, 39, 4, 11)
            brush.cone(ink.ridge, 204, 39.4, 6.4, 17)
            brush.line(ink.accent, 0.9, [(204, 23), (204, 19.6)])
            brush.block(ink.pale, 208, 66, 18, 20)
            brush.context.dome(217, base: 66, width: 18, height: 11, ink.mid)
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.sand
            let ring = NativeEasternEuropeBrush.arc(
                CGPoint(x: 119, y: 112), CGSize(width: 41, height: 41), from: 180, to: 0)
            brush.shape(
                brush.dim(stone, 0.46),
                NativeEasternEuropeBrush.arc(CGPoint(x: 119, y: 112), CGSize(width: 42, height: 42), from: 180, to: 60)
                    + NativeEasternEuropeBrush.arc(
                        CGPoint(x: 122, y: 112), CGSize(width: 40, height: 38), from: 60, to: 180))
            brush.shape(
                stone,
                [(62, 112), (62, 87), (112, 62.4), (119, 61), (126, 62.4), (178, 87), (178, 112), (160, 112)]
                    + ring.reversed() + [(78, 112)])
            for index in 0..<15 {
                let angle = (6 + Double(index) * 12) * .pi / 180
                brush.line(
                    brush.dim(stone, 0.26), 0.8,
                    [
                        (119 + 41 * cos(angle), 112 - 41 * sin(angle)),
                        (119 + 45.4 * cos(angle), 112 - 45.4 * sin(angle)),
                    ])
            }
            for (left, top, wide) in [
                (68.0, 96.0, 9.0), (66, 103, 7), (82, 86, 8), (150, 84, 9), (163, 92, 8), (164, 102, 9), (72, 90, 6),
            ] { brush.box(brush.dim(stone, 0.18), left, top, wide, 1.1) }
            brush.line(brush.dim(stone, 0.3), 1.2, [(62, 88), (112, 63.6), (119, 62.2), (126, 63.6), (178, 88)])
            brush.line(brush.lit(stone, 0.6), 2.2, [(62, 84.6), (112, 60), (119, 58.6), (126, 60), (178, 84.6)])
            tower(brush, CGRect(x: 50, y: 62, width: 20, height: 52), roof: 11)
            tower(brush, CGRect(x: 168, y: 52, width: 24, height: 62), roof: 14)
        }

        private static func tower(_ brush: NativeEasternEuropeBrush, _ frame: CGRect, roof: Double) {
            let ink = brush.ink, stone = brush.lit(brush.sand, 0.35)
            brush.block(stone, frame.minX, frame.minY, frame.width, frame.height)
            for (index, part) in [0.1, 0.42, 0.16, 0.36, 0.06].enumerated() {
                let top = frame.minY + 9 + Double(index) * 9
                brush.box(brush.dim(stone, 0.16), frame.minX + frame.width * part, top, frame.width * 0.24, 1.1)
            }
            for (part, drop) in [(0.24, 5.0), (0.56, 5), (0.38, 20), (0.38, 33)] {
                brush.box(brush.lit(stone, 0.6), frame.minX + frame.width * part - 0.8, frame.minY + drop - 0.8, 4, 6.4)
                brush.box(ink.deep, frame.minX + frame.width * part, frame.minY + drop, 2.4, 4.8)
            }
            brush.tiles(
                brush.dim(ink.stone, 0.24),
                CGRect(x: frame.minX, y: frame.minY - roof, width: frame.width, height: roof),
                inset: frame.width * 0.42, eave: 2.4)
        }

        static let banks: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), rock = brush.dim(brush.sand, 0.34)
            brush.shape(rock, [(34, 124), (42, 116), (50, 108), (74, 106), (82, 112), (88, 124)])
            brush.shape(brush.lit(rock, 0.3), [(42, 118), (50, 108), (74, 106), (66, 113), (56, 115), (48, 120)])
            brush.shape(brush.shade(rock), [(74, 106), (82, 112), (88, 124), (74, 124), (68, 116)])
            brush.shape(rock, [(146, 124), (152, 117), (160, 108), (182, 104), (221, 102), (221, 124)])
            brush.shape(
                brush.lit(rock, 0.3),
                [(150, 120), (160, 108), (182, 104), (221, 102), (221, 106), (186, 110), (172, 118)])
            brush.shape(brush.shade(rock), [(146, 124), (152, 117), (172, 117), (178, 124)])
            brush.boulder(rock, 82, 124, 15, 6)
            brush.boulder(rock, 136, 124, 17, 7)
            brush.shape(river(ink), [(8, 130), (22, 121.4), (221, 121.4), (221, 130)])
            brush.shape(ink.stone, [(34, 121.4), (90, 121.4), (88, 122.4), (34, 122.4)])
            brush.shape(ink.stone, [(140, 121.4), (221, 121.4), (221, 122.4), (142, 122.4)])
            brush.tree(46, 112, 14, 22)
            brush.shrub(58, 110, 13, 6)
            brush.tree(182, 110, 13, 20)
            brush.house(CGRect(x: 196, y: 84, width: 26, height: 24), roof: 9, columns: 4, rows: 2)
            brush.tree(195, 114, 13, 21)
            brush.shrub(204, 116, 18, 8)
            for left in [160.0, 174] {
                brush.line(ink.deep, 0.9, [(left, 118), (left, 110)])
                brush.shape(ink.roof, [(left - 5, 112), (left, 108), (left + 5, 112)])
            }
            brush.ripples([(100, 117, 12), (124, 119, 9), (146, 125, 14), (186, 126.4, 14)])
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = NativeEasternEuropeBrush(context, ink).moved(20 + 74 * travel, 127.4 + sin(travel * 14) * 0.4)
            place.wake(-12, -2, 13, travel * 20)
            let brush = place.turned(sin(travel * 14 + 1) * 1.6, (15, 0))
            brush.box(ink.ridge, -2.6, -7, 2.4, 5)
            brush.line(ink.ridge, 0.9, [(-1.4, -3), (-2.4, 1)])
            for post in [5.0, 13.4, 21.8] { brush.line(ink.deep, 0.9, [(post, -4), (post, -14)]) }
            for seat in [6.6, 11.8, 17] { brush.box(brush.shade(ink.roof), seat, -6.6, 3.4, 2.6) }
            brush.blob(ink.pale, [(1, -13.6), (3, -16.4), (13.4, -17), (24, -16.4), (26, -13.6), (13.4, -13.4)])
            for stripe in [5.4, 11.2, 17] { brush.box(ink.roof, stripe, -16, 3, 2.6) }
            brush.blob(
                ink.accent, [(-2, -5), (6, -4.4), (20, -4.4), (32, -7), (27, -0.6), (18, 1.4), (4, 1.4), (-1, 0)])
            brush.thread(brush.shade(ink.accent), 1.1, [(0.4, -1), (8, -0.2), (18, -0.4), (25, -2)])
            brush.thread(ink.pale, 0.9, [(0, -3), (8, -2.4), (20, -2.6), (28, -4.4)])
            place.shape(ink.pale, [(23, 1.4), (27, -1.2 + sin(travel * 20) * 0.6), (31, 1.4)])
        }
    }
#endif
