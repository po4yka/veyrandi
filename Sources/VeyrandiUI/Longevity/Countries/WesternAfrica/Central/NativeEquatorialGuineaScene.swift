#if os(iOS)
    import SwiftUI

    enum NativeEquatorialGuineaScene {
        static let peak: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope,
                [
                    (40, 134), (60, 114), (82, 96), (100, 80), (116, 70), (134, 66), (160, 62), (190, 58), (226, 54),
                    (226, 134),
                ])
            context.westAfricaCurve(
                ink.stone, [(100, 80), (116, 70), (124, 68), (116, 84), (100, 100), (82, 110), (76, 104), (90, 90)])
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(36, 134), (58, 120), (84, 110), (120, 104), (170, 102), (226, 100), (226, 134)])
            context.westAfricaPalm(91, base: 118, height: 56, lean: -3, ink)
            context.westAfricaPalm(211, base: 116, height: 82, lean: 2, ink)
            context.westAfricaFoliage(ink, [(99, 108, 6), (108, 107, 6), (207, 104, 7), (218, 102, 8)])
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            middle(context, ink)
            tower(context.westAfricaLocal(130, 122), ink)
            tower(context.westAfricaLocal(186, 122), ink)
            context.westAfricaBoxes(ink.pale, [.westAfrica(114, 119, 88, 2), .westAfrica(111, 121, 94, 2)])
            context.westAfricaBox(ink.slope, 108, 123, 100, 2)
        }

        private static func middle(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaBox(ink.westAfricaSand, 142, 66, 32, 56)
            context.westAfricaShape(
                ink.stone,
                [(141, 67), (146, 58), (150, 56), (154, 48), (158, 44), (162, 48), (166, 56), (170, 58), (175, 67)])
            context.westAfricaShape(
                ink.westAfricaSand,
                [
                    (144.6, 69), (144.6, 67), (148, 60.4), (151.4, 58.4), (155.4, 50.4), (158, 47.6), (160.6, 50.4),
                    (164.6, 58.4), (168, 60.4), (171.4, 67), (171.4, 69),
                ])
            context.westAfricaBoxes(ink.slope, [.westAfrica(157.4, 36, 1.3, 9), .westAfrica(155.2, 38.4, 5.6, 1.3)])
            context.westAfricaDots(ink.stone, [(158, 58, 4.2)])
            context.westAfricaDots(ink.deep, [(158, 58, 3)])
            context.westAfricaBoxes(ink.stone, [.westAfrica(157.6, 55, 0.8, 6), .westAfrica(155, 57.6, 6, 0.8)])
            context.westAfricaLancets(ink.stone, [.westAfrica(148.6, 68.4, 8, 14), .westAfrica(159.4, 68.4, 8, 14)])
            context.westAfricaLancets(ink.deep, [.westAfrica(150, 70.4, 5.2, 12), .westAfrica(160.8, 70.4, 5.2, 12)])
            context.westAfricaBox(ink.stone, 142, 82, 32, 5)
            context.westAfricaLancets(ink.ridge, (0..<7).map { .westAfrica(143.6 + Double($0) * 4.2, 83, 2.6, 3.4) })
            context.westAfricaLancets(ink.stone, [.westAfrica(144, 88, 28, 34)])
            context.westAfricaLancets(ink.westAfricaSandShade, [.westAfrica(146.6, 91.4, 22.8, 30.6)])
            context.westAfricaDots(ink.stone, [(158, 98.4, 4.6)])
            context.westAfricaDots(ink.accent, [(158, 98.4, 3.3)])
            context.westAfricaBoxes(ink.stone, [.westAfrica(157.6, 95, 0.8, 7), .westAfrica(154.6, 98, 6.8, 0.8)])
            context.westAfricaBox(ink.stone, 147, 104, 22, 1.6)
            context.westAfricaLancets(
                ink.deep,
                [.westAfrica(148.4, 107, 5, 15), .westAfrica(155, 106.4, 6, 15.6), .westAfrica(162.6, 107, 5, 15)])
        }

        private static func tower(_ side: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.westAfricaSand, shade = ink.westAfricaSandShade, trim = ink.stone
            side.westAfricaBox(light, -12, -84, 24, 84)
            side.westAfricaBox(shade, 6, -84, 6, 84)
            for edge in [-13.4, 9.6] {
                side.westAfricaBox(edge < 0 ? trim : ink.slope, edge, -82, 3.8, 82)
                side.westAfricaShape(trim, [(edge - 0.4, -82), (edge + 1.9, -91), (edge + 4.2, -82)])
            }
            side.westAfricaBoxes(
                trim,
                [
                    .westAfrica(-13.6, -44, 27.2, 2.4), .westAfrica(-13.6, -3, 27.2, 3),
                    .westAfrica(-13.6, -84, 27.2, 2.4),
                ])
            side.westAfricaDots(trim, [(0, -34, 5)])
            side.westAfricaDots(ink.deep, [(0, -34, 3.7)])
            side.westAfricaBoxes(trim, [.westAfrica(-0.4, -38, 0.9, 8), .westAfrica(-4, -34.4, 8, 0.9)])
            side.westAfricaLancets(trim, [.westAfrica(-7.6, -26, 7, 20), .westAfrica(0.6, -26, 7, 20)])
            side.westAfricaLancets(ink.deep, [.westAfrica(-6.4, -23.6, 4.6, 17), .westAfrica(1.8, -23.6, 4.6, 17)])
            side.westAfricaLancets(trim, [.westAfrica(-7.6, -76, 7, 25), .westAfrica(0.6, -76, 7, 25)])
            side.westAfricaLancets(ink.deep, [.westAfrica(-6.4, -73.4, 4.6, 22), .westAfrica(1.8, -73.4, 4.6, 22)])
            side.westAfricaBox(trim, -9, -50.4, 18, 4.4)
            side.westAfricaBoxes(ink.ridge, (0..<5).map { .westAfrica(-7.6 + Double($0) * 3.3, -49.4, 1.7, 2.6) })
            side.westAfricaBox(light, -8, -97, 16, 13)
            side.westAfricaBox(shade, 4, -97, 4, 13)
            side.westAfricaLancets(ink.deep, [.westAfrica(-5.4, -95, 3.6, 10), .westAfrica(-0.4, -95, 3.6, 10)])
            side.westAfricaBox(trim, -9, -98, 18, 1.8)
            for edge in [-8.6, 5.8] {
                side.westAfricaShape(trim, [(edge, -98), (edge + 1.4, -103.4), (edge + 2.8, -98)])
            }
            side.westAfricaShape(ink.slope, [(-6, -98), (0, -112), (6, -98)])
            side.westAfricaShape(ink.mid, [(1.4, -98), (0, -112), (6, -98)])
            side.westAfricaBox(ink.mid, -0.6, -116, 1.2, 5)
        }

        static let square: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(24, 135), (54, 126), (90, 122.4), (112, 124), (124, 135)])
            context.westAfricaCurve(ink.westAfricaMeadow, [(194, 135), (204, 124.4), (226, 122), (226, 135)])
            context.westAfricaShape(ink.westAfricaSandShade, [(112, 131), (124, 124.6), (196, 124.6), (208, 131)])
            context.westAfricaFoliage(ink, [(106, 121, 5), (114, 122.4, 4.6), (206, 122, 5.4), (216, 120, 7)])
            context.westAfricaDots(
                ink.roof, [(104, 119, 1), (109, 121, 1), (115, 120.6, 1), (205, 120, 1), (214, 117, 1), (219, 119, 1)])
            context.westAfricaGrass(ink.leaf, [(100, 129.6, 6), (110, 130, 5), (216, 130, 6)])
            context.ground(ink)
        }

        static let frog: NativeCountryTravel = { context, ink, travel in
            let hop = travel * 5, step = floor(hop), part = hop - step
            let leap = max(0, min(1, (part - 0.25) / 0.6)), high = sin(leap * .pi)
            var frog = context.westAfricaLocal(8 + 8.6 * (step + leap), 129 - high * 14, scale: 1.12)
            frog.rotate(by: .degrees(-16 * high * (1 - 2 * leap) - 6 * high))
            let skin = ink.leaf.mix(with: ink.roof, by: 0.35), dark = ink.westAfricaForest
            let push = high * 9
            frog.westAfricaCurve(
                dark,
                [
                    (8 - push * 0.4, -7), (3 - push, -4), (-2 - push * 1.6, -1.6), (-3 - push * 1.6, 0),
                    (4 - push, -0.4), (9 - push * 0.4, -2.6),
                ])
            frog.westAfricaCurve(
                skin,
                [
                    (3, -5), (8, -11.6), (15, -16.6), (22, -18.6), (28, -16.6), (31, -12.6), (29, -9), (22, -5),
                    (12, -2.6), (5, -2),
                ])
            frog.westAfricaCurve(
                ink.accent, [(12, -3), (20, -5.6), (27, -9), (30.4, -11.4), (29, -8), (23, -3.6), (16, -1.6)])
            frog.westAfricaCurve(dark, [(7, -10.4), (15, -15.8), (21, -17.8), (16, -13), (10, -9.6)])
            frogFace(frog, ink, skin, dark)
            frogArms(frog, ink, skin, dark, high)
        }

        private static func frogArms(
            _ frog: GraphicsContext, _ ink: NativeCountryInk, _ skin: Color, _ dark: Color, _ high: Double
        ) {
            let push = high * 9, reach = high * 5
            frog.westAfricaCurve(
                dark,
                [
                    (21, -7), (24.4 + reach * 0.5, -5), (25 + reach, -1.4), (29 + reach, 0), (23 + reach, 0.2),
                    (20.6, -3),
                ])
            frog.westAfricaCurve(
                skin,
                [
                    (18.6, -7.4), (21.4 + reach * 0.5, -5), (21 + reach, -1.4), (25.6 + reach, 0), (18 + reach, 0.2),
                    (16.6, -4),
                ])
            frog.westAfricaCurve(
                skin,
                [
                    (3 - push * 0.3, -9), (9, -10), (13, -5.6), (9 - push * 0.4, -1.8), (3 - push * 0.8, -2.4),
                    (1 - push * 0.4, -5.6),
                ])
            frog.westAfricaCurve(
                skin,
                [
                    (3 - push, -3), (8 - push * 1.1, -2), (11 - push * 1.7, -0.6), (12 - push * 1.9, 0.3),
                    (2 - push * 1.7, 0.3), (0 - push, -1.4),
                ])
            frog.westAfricaLine(dark, 0.9, [(5 - push * 0.3, -8), (9 - push * 0.1, -7), (10 - push * 0.3, -4.2)])
        }

        private static func frogFace(_ frog: GraphicsContext, _ ink: NativeCountryInk, _ skin: Color, _ dark: Color) {
            frog.westAfricaDots(dark, [(20, -13, 1.1), (16.4, -10.4, 1.3), (23.4, -15, 0.9), (12.6, -8, 1)])
            frog.westAfricaLine(ink.ground, 0.9, [(24, -10.6), (28, -11.4), (31, -12.6)])
            frog.westAfricaDots(skin, [(25, -18, 2.7)])
            frog.westAfricaDots(ink.accent, [(25.6, -18.4, 1.9)])
            frog.westAfricaOval(ink.ground, 24.4, -19.2, 2.5, 1.6)
        }
    }
#endif
