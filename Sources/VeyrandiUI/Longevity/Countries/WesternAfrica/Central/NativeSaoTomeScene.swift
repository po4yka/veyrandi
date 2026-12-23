#if os(iOS)
    import SwiftUI

    enum NativeSaoTomeScene {
        static let needle: NativeCountryDrawing = { context, ink in
            context.cloud(92, 22, width: 27, ink)
            context.westAfricaCurve(
                ink.slope,
                [
                    (58, 135), (82, 106), (100, 92), (116, 86), (134, 80), (160, 78), (196, 66), (212, 58), (226, 56),
                    (226, 122),
                ])
            context.westAfricaCurve(
                ink.mid,
                [
                    (146, 100), (149, 80), (151, 60), (152, 40), (153.4, 24), (156.6, 13), (162, 8.6), (167.4, 10),
                    (171, 17), (173, 30),
                    (175, 48), (178, 66), (182, 84), (187, 100),
                ])
            context.westAfricaCurve(
                ink.ridge,
                [
                    (163, 12), (167, 11), (171, 17), (173, 30), (175, 48), (178, 66), (182, 84), (187, 100), (172, 100),
                    (169, 70), (167, 36),
                ])
            needleFace(context, ink)
            context.westAfricaFoliage(
                ink,
                [
                    (158, 11.6, 2.2), (163, 10.4, 2.4), (175.4, 56, 2.6), (151.6, 58, 2.4), (146, 92, 5), (156, 95, 5),
                    (170, 94, 6), (184, 93, 6),
                ])
        }

        private static func needleFace(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for streak in [
                [(156.0, 18.0), (155, 40), (153.6, 62), (152, 78), (155, 64), (157, 42), (157.6, 20)],
                [(161, 14), (161.4, 36), (161, 56), (160, 72), (163, 58), (163.6, 36), (162.6, 14)],
            ] { context.westAfricaCurve(ink.slope, streak) }
            for crack in [
                [(159.0, 24.0), (159.4, 44), (158, 66), (157, 84)], [(166, 20), (167.6, 42), (168.6, 62), (171, 84)],
                [(173, 44), (175.6, 64), (179, 84)],
            ] {
                context.westAfricaLine(ink.deep, 1.1, crack)
            }
            for ledge in [
                [(153.0, 46.0), (157, 47.4), (160, 46.4)], [(163, 52), (168, 53.4), (174, 52)],
                [(151, 66), (155, 67.4), (158, 66)],
            ] {
                context.westAfricaLine(ink.ridge, 0.9, ledge)
            }
            for (left, top) in [(150.0, 74.0), (154.4, 82), (160, 70), (163.4, 80), (173, 78)] {
                context.westAfricaCurve(
                    ink.haze,
                    [(left, top), (left - 1.2, top + 10), (left - 1.6, 100), (left + 1.6, 100), (left + 1.2, top + 8)])
            }
        }

        static let rainforest: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaForest,
                [(50, 134), (66, 116), (84, 106), (108, 100), (140, 97), (176, 95), (226, 84), (226, 134)])
            context.westAfricaPalm(98, base: 106, height: 42, lean: -5, ink)
            context.westAfricaPalm(128, base: 102, height: 48, lean: -2, ink)
            context.westAfricaPalm(203, base: 94, height: 52, lean: 4, ink)
            context.westAfricaFoliage(
                ink,
                [
                    (76, 110, 5), (86, 106, 6), (98, 102, 6), (110, 100, 7), (123, 98, 6), (136, 98, 7), (150, 98, 6),
                    (164, 98, 7), (178, 95, 7),
                    (191, 92, 8), (205, 88, 8), (218, 84, 9),
                ])
            for (left, top) in [(140.0, 101.0), (164, 99), (188, 101)] {
                context.westAfricaBoxes(
                    ink.westAfricaThatchShade,
                    (0..<3).map { .westAfrica(left + 1.4 + Double($0) * 7.4, top + 11, 1.6, 10) })
                context.westAfricaBox(ink.westAfricaThatch, left, top, 19, 12)
                context.westAfricaBox(ink.westAfricaThatchShade, left + 13.4, top, 5.6, 12)
                context.westAfricaBoxes(
                    ink.westAfricaThatchShade, (0..<3).map { .westAfrica(left, top + 3 + Double($0) * 3, 13.4, 0.8) })
                context.westAfricaBoxes(ink.ground, [.westAfrica(left + 5, top + 3.4, 4, 8.6)])
                context.westAfricaShape(
                    ink.roof,
                    [(left - 2.6, top + 1), (left + 3, top - 7), (left + 16, top - 7), (left + 21.6, top + 1)])
                context.westAfricaShape(
                    ink.westAfricaClayShade,
                    [(left + 12.6, top + 1), (left + 11, top - 7), (left + 16, top - 7), (left + 21.6, top + 1)])
            }
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSand, [(70, 128), (92, 116.4), (120, 114.6), (160, 116), (226, 113.6), (226, 130)])
            context.westAfricaCurve(
                ink.pale,
                [(0, 137), (24, 125.4), (52, 121), (80, 118.4), (112, 118), (150, 119.8), (226, 117.6), (226, 136)])
            context.westAfricaCurve(
                ink.mid,
                [(0, 138), (24, 127), (52, 122.6), (80, 120), (112, 119.6), (150, 121.6), (226, 119.4), (226, 136)])
            let hull = context.westAfricaLocal(178, 119.6, scale: 0.8)
            hull.westAfricaCurve(
                ink.westAfricaThatchShade, [(-1, -7), (8, -3.6), (24, -3), (38, -6.6), (32, 0.6), (8, 0.8)])
            hull.westAfricaCurve(
                ink.westAfricaClay, [(1, -6), (9, -3.2), (24, -2.6), (36, -5.8), (24, -1.4), (8, -1.8)])
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(126, 124, 16, 1), .westAfrica(168, 125.4, 20, 1), .westAfrica(150, 127.6, 12, 1),
                    .westAfrica(196, 123, 14, 1),
                ])
            context.westAfricaCurve(ink.ridge, [(200, 133), (203, 124), (211, 120), (226, 119), (226, 133)])
            context.westAfricaCurve(ink.slope, [(204, 125), (211, 120.8), (218, 121.4), (212, 124.8)])
            context.ground(ink)
        }

        static let dolphins: NativeCountryTravel = { context, ink, travel in
            var sea = context
            sea.clip(to: Path(CGRect(x: 0, y: 0, width: 220, height: 126.4)))
            for (left, shift, size) in [(1.0, 0.7, 0.84), (42, 0.95, 1.06)] {
                let arc = (travel * 2.5 + shift).truncatingRemainder(dividingBy: 1), center = left + 16 + 48 * travel
                let height = sin(arc * .pi) * 25 - 5, lean = -46 * cos(arc * .pi)
                var body = sea
                body.translateBy(x: center, y: 126.4 - height * size)
                body.rotate(by: .degrees(lean))
                body.scaleBy(x: size, y: size)
                dolphin(body, ink)
                let splash = context.westAfricaLocal(center, 127, scale: size)
                splash.westAfricaCurve(
                    ink.pale, [(-12, 0), (-8, -3.4), (-4, -1.6), (0, -4.4), (4, -1.6), (9, -3), (13, 0)])
                splash.westAfricaDots(
                    ink.pale,
                    [
                        (-10, -6 * sin(arc * .pi) - 1, 0.9), (8, -7 * sin(arc * .pi) - 1, 1),
                        (-4, -8 * sin(arc * .pi), 0.8),
                    ])
                splash.westAfricaBox(ink.pale, -17, 0.4, 34, 1)
            }
        }

        private static func dolphin(_ body: GraphicsContext, _ ink: NativeCountryInk) {
            body.westAfricaCurve(
                ink.deep,
                [
                    (-15, 1), (-20, -2.4), (-23, -6), (-19, -4.4), (-16, -1.8), (-18, 3), (-22, 5.4), (-17.6, 4.8),
                    (-13.6, 2.6),
                ])
            body.westAfricaCurve(
                ink.ridge,
                [
                    (-16, 1), (-9, -4), (-1, -7), (7, -6.8), (13, -4), (15.6, -1), (13, 2.6), (6, 4.6), (-3, 4.4),
                    (-10, 3),
                ])
            body.westAfricaCurve(ink.ridge, [(12, -3), (17, -0.6), (20.6, 0.8), (20, 2.2), (15.6, 2.6), (11, 2.6)])
            body.westAfricaCurve(
                ink.stone, [(-10, 2.6), (-2, 2), (6, 1.4), (12, 1.6), (19.6, 1.9), (13, 3.2), (6, 4.8), (-3, 4.6)])
            body.westAfricaShape(ink.deep, [(-3.6, -6), (-4.4, -11.6), (-1.4, -9.6), (3, -6.6)])
            body.westAfricaCurve(ink.deep, [(5, 2), (3, 6), (-0.6, 9), (0, 5.4), (1.6, 2.2)])
            body.westAfricaDots(ink.ground, [(12.4, -0.6, 0.8)])
            body.westAfricaLine(ink.deep, 0.8, [(13.6, 1.4), (17, 1.4), (20, 1.3)])
        }
    }
#endif
