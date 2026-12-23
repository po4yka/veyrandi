#if os(iOS)
    import SwiftUI

    enum NativeSierraLeoneScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope,
                [
                    (32, 136), (54, 108), (70, 92), (82, 76), (94, 66), (106, 68), (120, 56), (134, 46), (150, 50),
                    (170, 58), (192, 44), (208, 38), (228, 48), (228, 130),
                ])
            context.westAfricaCurve(
                ink.stone,
                [(94, 66), (106, 68), (120, 56), (134, 46), (128, 62), (114, 78), (98, 92), (86, 96), (90, 80)])
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(40, 135), (62, 112), (84, 98), (110, 92), (140, 86), (180, 76), (228, 70), (228, 130)])
            context.westAfricaFoliage(
                ink, [(64, 112, 6), (74, 106, 7), (178, 72, 7), (196, 66, 8), (212, 66, 8), (120, 92, 7), (132, 88, 7)])
            for (left, top) in [(183.0, 52.0), (196, 50), (210, 46)] {
                context.westAfricaBox(ink.pale, left, top, 9, 6)
                context.westAfricaShape(ink.roof, [(left - 1, top), (left + 4.5, top - 3.6), (left + 10, top)])
            }
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            nave(context, ink)
            let shade = ink.roof.mix(with: ink.deep, by: 0.5)
            context.westAfricaBox(ink.westAfricaClayShade, 130, 32, 28, 88)
            context.westAfricaBox(shade, 149, 32, 9, 88)
            var stones = Path()
            for row in 0..<14 {
                let top = 34 + Double(row) * 6, shift = Double(row % 2) * 2.4
                for left in [131.6, 137.6, 143.6] { stones.addRect(.westAfrica(left + shift, top, 3, 1.4)) }
            }
            context.fill(stones, with: .color(ink.roof))
            for (left, color) in [(129.0, ink.roof), (155.8, ink.westAfricaClayShade)] {
                context.westAfricaBox(color, left, 30, 3.4, 90)
                context.westAfricaShape(color, [(left - 0.4, 30), (left + 1.7, 19), (left + 3.8, 30)])
            }
            for (left, color) in [
                (133.6, ink.westAfricaClayShade), (139.6, ink.westAfricaClayShade), (145.6, shade), (151, shade),
            ] {
                context.westAfricaBox(color, left, 28.4, 3.6, 4)
            }
            context.westAfricaBoxes(
                ink.westAfricaClay,
                [
                    .westAfrica(128.4, 34, 31.4, 1.5), .westAfrica(128.4, 58, 31.4, 1.3),
                    .westAfrica(128.4, 92, 31.4, 1.5),
                ])
            context.westAfricaDots(ink.pale, [(144, 46.4, 6)])
            context.westAfricaDots(ink.deep, [(144, 46.4, 4.8)])
            context.westAfricaDots(ink.pale, [(144, 46.4, 4)])
            context.westAfricaLine(ink.ground, 0.9, [(144, 43.4), (144, 46.4), (146.2, 47.8)])
            context.westAfricaLancets(ink.westAfricaClay, [.westAfrica(136.4, 61.4, 15.2, 25)])
            context.westAfricaLancets(ink.pale, [.westAfrica(138, 66, 5.4, 18.6), .westAfrica(144.6, 66, 5.4, 18.6)])
            context.westAfricaBoxes(ink.slope, (0..<5).map { .westAfrica(138, 71 + Double($0) * 2.8, 12, 1) })
            context.westAfricaLancets(ink.westAfricaClay, [.westAfrica(136, 97, 16, 23)])
            context.westAfricaLancets(ink.ground, [.westAfrica(138.6, 101, 10.8, 19)])
            boardHouse(context, ink)
        }

        private static func nave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaBox(ink.westAfricaSand, 156, 72, 64, 12)
            context.westAfricaLancets(ink.deep, (0..<5).map { .westAfrica(163 + Double($0) * 12, 74.4, 4.4, 8) })
            context.westAfricaShape(ink.slope, [(156, 60), (220, 60), (220, 73), (156, 73)])
            context.westAfricaBoxes(ink.stone, (0..<4).map { .westAfrica(156, 62.4 + Double($0) * 2.8, 64, 0.9) })
            context.westAfricaShape(ink.slope, [(156, 82), (220, 82), (220, 92), (156, 92)])
            context.westAfricaBox(ink.stone, 156, 82, 64, 1.6)
            context.westAfricaBox(ink.westAfricaClayShade, 156, 92, 64, 28)
            for bay in 0..<5 {
                let left = 160 + Double(bay) * 12.8
                context.westAfricaLancets(ink.westAfricaClay, [.westAfrica(left + 3, 95, 7.6, 18)])
                context.westAfricaLancets(ink.deep, [.westAfrica(left + 4.3, 97.4, 5, 15.6)])
                context.westAfricaBox(ink.roof, left - 1.6, 88, 3.4, 32)
                context.westAfricaShape(ink.westAfricaClay, [(left - 2, 88), (left + 0.1, 82), (left + 2.2, 88)])
            }
        }

        private static func boardHouse(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaBox(ink.westAfricaClayShade, 86, 108, 36, 12)
            for (left, top) in [
                (87.0, 110.0), (96, 110), (105, 110), (114, 110), (90, 114.6), (99, 114.6), (108, 114.6),
            ] {
                context.westAfricaBox(ink.roof, left, top, 5, 2.4)
            }
            context.westAfricaBox(ink.pale, 85, 72, 28, 36)
            context.westAfricaBox(ink.stone, 113, 72, 10, 36)
            context.westAfricaBoxes(ink.haze, (0..<10).map { .westAfrica(85, 74.6 + Double($0) * 3.4, 28, 0.8) })
            for top in [76.6, 93] {
                for left in [88.6, 97.4, 106.2] {
                    context.westAfricaBox(ink.deep, left, top, 4, 10)
                    context.westAfricaBoxes(
                        ink.leaf, [.westAfrica(left - 1.7, top, 1.7, 10), .westAfrica(left + 4, top, 1.7, 10)])
                }
                context.westAfricaBox(ink.deep, 116, top, 3.6, 10)
            }
            context.westAfricaBox(ink.leaf, 84, 88.6, 40, 1.5)
            context.westAfricaShape(ink.ridge, [(80, 72), (88, 58), (116, 58), (128, 72)])
            context.westAfricaShape(ink.mid, [(80, 72), (88, 58), (106, 58), (113, 72)])
            context.westAfricaBox(ink.pale, 92, 60, 12, 10)
            context.westAfricaBox(ink.deep, 96, 62.4, 4, 6)
            context.westAfricaShape(ink.roof, [(89.6, 60.6), (98, 53), (106.4, 60.6)])
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.westAfricaPalm(77, base: 124, height: 54, lean: -7, ink)
            context.westAfricaShape(ink.stone, [(50, 131), (62, 119), (220, 119), (220, 131)])
            context.westAfricaBox(ink.pale, 62, 119, 158, 1.8)
            context.westAfricaShape(ink.ridge, [(38, 131), (50, 124.6), (220, 124.6), (220, 131)])
            context.westAfricaFoliage(ink, [(176, 117, 5), (186, 115, 6), (212, 112, 7), (221, 115, 7)])
            context.ground(ink)
        }

        static let keke: NativeCountryTravel = { context, ink, travel in
            let cab = context.westAfricaLocal(8 + 58 * travel, 129, scale: 1.06)
            cab.westAfricaDots(ink.ridge, [(13, -3.8, 3.8)])
            cab.westAfricaShape(ink.haze, [(24.4, -27), (27, -27), (33, -14.6), (30.4, -14)])
            cab.westAfricaShape(ink.westAfricaHide, [(2, -13), (2, -26), (13, -27), (13, -13)])
            cab.westAfricaCurve(ink.roof, [(13, -9), (13, -18), (15.4, -18.6), (16.6, -12), (22, -11.4), (22, -8.6)])
            cab.westAfricaLine(ink.ground, 1, [(28.6, -10), (27, -15.4), (24.6, -16.4)])
            cab.westAfricaShape(
                ink.accent,
                [
                    (0, -4), (-0.4, -13), (1, -15), (13, -15), (14, -7), (24, -7), (28, -13.6), (32.6, -15),
                    (35.4, -12.4),
                    (36.4, -8.6), (33, -8.8), (29.6, -7.8), (27, -4),
                ])
            cab.westAfricaShape(ink.westAfricaThatchShade, [(0, -4), (0, -6), (27.6, -6), (27, -4)])
            cab.westAfricaBoxes(ink.pale, [.westAfrica(0.8, -11.6, 12.2, 1.4)])
            cab.westAfricaCurve(
                ink.ground,
                [
                    (-0.4, -14), (-0.6, -22), (1.4, -28), (7, -30.4), (17, -30.6), (25, -29.4), (28, -27.2), (27, -26),
                    (18, -26.6), (12.6, -26), (12, -20), (12, -14),
                ])
            cab.westAfricaShape(ink.ground, [(26, -27.6), (28, -27.2), (34, -14.6), (32.4, -14.6)])
            cab.westAfricaCurve(ink.haze, [(3.4, -19), (3.4, -24.4), (6, -25.4), (8.8, -24.6), (8.8, -19)])
            cab.westAfricaCurve(
                ink.accent, [(26.6, -5), (28, -9.4), (32.4, -10.4), (36.6, -8), (37.4, -4.6), (34, -7.4), (30, -7)])
            cab.westAfricaLine(ink.ground, 1.4, [(31.4, -10), (32.4, -3.4)])
            cab.westAfricaDots(ink.pale, [(35, -13, 1.5)])
            for (wheel, size) in [(6.4, 4.2), (32.4, 3.6)] {
                cab.westAfricaDots(ink.ground, [(wheel, -size, size)])
                cab.westAfricaDots(ink.stone, [(wheel, -size, size * 0.5)])
                let turn = travel * 14, reach = (cos(turn) * 1.8, sin(turn) * 1.8)
                cab.westAfricaLine(
                    ink.ground, 0.8,
                    [(wheel - reach.0, -size - reach.1), (wheel, -size), (wheel + reach.0, -size + reach.1)])
            }
        }
    }
#endif
