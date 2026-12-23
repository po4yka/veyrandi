#if os(iOS)
    import SwiftUI

    enum NativeRomaniaScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(
                NativeEasternEuropePeak(apex: (96, 46), left: 38, right: 160, base: 124, snow: 0.18, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (206, 26), left: 130, right: 290, base: 124, snow: 0.22, tint: ink.haze))
            let wood = ink.leaf.mix(with: ink.slope, by: 0.5)
            brush.land(wood, [(36, 131), (62, 106), (92, 90), (130, 84), (180, 78), (221, 62)])
            for (center, base) in [(66.0, 108.0), (76, 101), (86, 97), (207, 72), (217, 68)] {
                brush.fir(center, base, 9, 17, brush.dim(wood, 0.12))
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), wall = brush.lit(brush.sand, 0.46)
            crag(brush)
            brush.block(wall, 122, 60, 32, 28)
            brush.tiles(ink.roof, CGRect(x: 122, y: 44, width: 34, height: 16), inset: 6)
            brush.block(wall, 142, 34, 25, 54)
            for (left, top) in [(146.0, 40.0), (154, 40), (149, 52), (149, 66)] { window(brush, left, top) }
            brush.corbels(154.5, 37, 25, count: 8)
            brush.box(brush.lit(wall, 0.4), 140.8, 33, 27.4, 2)
            brush.shape(ink.roof, [(138.6, 33.4), (150, 13), (159, 13), (170.4, 33.4)])
            brush.shape(brush.shade(ink.roof), [(160, 33.4), (156, 13), (159, 13), (170.4, 33.4)])
            for post in [151.0, 158] { brush.line(ink.deep, 0.9, [(post, 13), (post, 9.4)]) }
            brush.block(wall, 164, 54, 34, 34)
            brush.shape(ink.roof, [(161, 55), (172, 36), (191, 36), (201, 55)])
            brush.shape(brush.shade(ink.roof), [(190, 55), (186, 36), (191, 36), (201, 55)])
            brush.block(wall, 172, 28, 4, 12)
            brush.box(ink.ridge, 171, 27, 6, 1.6)
            timber(brush, wall)
            brush.drum(wall, (200, 90), 13, 42, top: 0.96)
            brush.spire(ink.roof, 200, 48.6, 18, 19)
            window(brush, 197.6, 54)
            brush.drum(wall, (118, 96), 21, 46, top: 0.96)
            brush.corbels(118, 53, 21, count: 7)
            brush.spire(ink.roof, 118, 50.6, 28, 27)
            for (left, top) in [(112.0, 57.0), (119, 57), (115, 72), (131, 66), (136, 66), (132, 78)] {
                window(brush, left, top)
            }
        }

        private static func window(_ brush: NativeEasternEuropeBrush, _ left: Double, _ top: Double) {
            brush.box(brush.dim(brush.ink.stone, 0.1), left - 0.8, top - 0.8, 4.4, 6.4)
            brush.box(brush.ink.deep, left, top, 2.8, 4.8)
        }

        private static func timber(_ brush: NativeEasternEuropeBrush, _ wall: Color) {
            let wood = brush.dim(brush.ink.roof, 0.5)
            brush.box(wall, 166, 56, 29, 11)
            for index in 0..<6 {
                let left = 166.5 + Double(index) * 5.6
                brush.line(wood, 1, [(left, 56), (left, 67)])
                if index < 5 { brush.line(wood, 0.8, [(left, 66), (left + 5.6, 61)]) }
            }
            for top in [56.0, 61, 67] { brush.line(wood, 1, [(165.4, top), (195.4, top)]) }
            for left in [170.0, 179, 188] { window(brush, left, 73) }
        }

        private static func crag(_ brush: NativeEasternEuropeBrush) {
            let rock = brush.dim(brush.sand, 0.34)
            brush.shape(
                rock,
                [
                    (84, 122), (92, 112), (98, 102), (106, 95), (112, 90), (126, 86), (196, 84), (208, 90), (214, 98),
                    (221, 102), (221, 122),
                ])
            brush.shape(
                brush.lit(rock, 0.3),
                [(92, 112), (98, 102), (106, 95), (112, 90), (128, 88), (118, 100), (108, 110), (104, 120)])
            brush.shape(
                brush.dim(rock, 0.26),
                [(146, 86), (164, 85), (160, 98), (166, 110), (160, 122), (142, 122), (148, 104)])
            brush.shape(
                brush.dim(rock, 0.32),
                [(196, 84), (208, 90), (214, 98), (221, 102), (221, 122), (196, 122), (202, 104)])
            for crack in [[(130.0, 94.0), (127, 104), (132, 114)], [(180, 92), (184, 102), (180, 112)]] {
                brush.line(brush.dim(rock, 0.44), 0.9, crack)
            }
        }

        static let forest: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, base, tall) in [
                (58.0, 117.0, 24.0), (69, 116, 32), (80, 116, 27), (91, 116, 21), (101, 117, 17), (137, 117, 18),
                (150, 116, 26), (162, 117, 20), (186, 117, 23), (208, 116, 30), (218, 117, 24),
            ] { brush.fir(center, base, tall * 0.5, tall) }
            brush.land(brush.lit(ink.leaf, 0.24), [(26, 131), (46, 119), (90, 114.6), (150, 114), (221, 113)])
            for (left, base) in [(112.0, 117.0), (172, 117), (196, 116)] { brush.shrub(left, base, 13, 5) }
            brush.shape(brush.sand, [(20, 130), (28, 126.8), (221, 126.8), (221, 130)])
            for left in stride(from: 32.0, to: 221, by: 6) {
                brush.box(brush.dim(ink.roof, 0.5), left, 127.2, 3.4, 1.4)
            }
            brush.box(ink.deep, 28, 126.2, 193, 1)
            context.ground(ink)
        }

        static func steam(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(17 + 54 * travel, 126.4), turn = travel * 21
            brush.puffs(56, -23, travel * 9)
            brush.box(ink.deep, 0, -4.6, 30, 1.8)
            brush.block(ink.accent, 1, -13, 25, 8.6)
            brush.box(brush.shade(ink.accent), 1, -5.8, 25, 1.4)
            brush.panes(CGRect(x: 2.4, y: -11.8, width: 22.4, height: 4.4), columns: 5, rows: 1)
            brush.shape(ink.pale, [(-0.6, -13), (1, -15), (26, -15), (27.6, -13)])
            for center in [5.4, 10, 18, 22.6] { brush.roller(center, 0, 1.9, turn * 1.3) }
            engine(brush, turn)
        }

        private static func engine(_ brush: NativeEasternEuropeBrush, _ turn: Double) {
            let ink = brush.ink, coat = brush.lit(ink.deep, 0.12)
            brush.box(ink.roof, 30, -6.4, 33, 2)
            brush.block(coat, 31, -16, 10, 10)
            brush.box(ink.pale, 33, -14, 5, 4)
            brush.shape(ink.ridge, [(29.6, -16), (31, -18), (41, -18), (42.6, -16)])
            brush.box(ink.ridge, 41, -14, 17, 8)
            brush.box(brush.lit(ink.ridge, 0.36), 41, -13.2, 17, 1.4)
            for left in [45.0, 51.4] { brush.box(ink.accent, left, -14, 1, 8) }
            brush.box(coat, 41, -10, 11, 4)
            brush.box(coat, 57.4, -14.6, 4, 9)
            brush.shape(coat, [(57.6, -14), (57, -21), (56, -22.6), (62, -22.6), (61, -21), (60.6, -14)])
            brush.arch(ink.accent, 48.6, -14, 4, 4)
            brush.box(coat, 53, -16.6, 2.4, 2.8)
            brush.oval(ink.pale, 61, -13.2, 2.2, 2.2)
            brush.shape(ink.roof, [(61, -6.4), (64.6, -6.4), (64.6, -3), (62.6, -1.4), (61, -3)])
            let hubs = [35.0, 41, 47, 53]
            for center in hubs { brush.wheel(center, 0, radius: 2.7, spokes: 2, turn: turn) }
            let swing = (cos(turn) * 1.4, sin(turn) * 1.4)
            brush.line(ink.pale, 1, [(35 + swing.0, -2.7 + swing.1), (53 + swing.0, -2.7 + swing.1), (59, -4)])
            brush.box(coat, 56.4, -5, 4.4, 2.6)
        }
    }
#endif
