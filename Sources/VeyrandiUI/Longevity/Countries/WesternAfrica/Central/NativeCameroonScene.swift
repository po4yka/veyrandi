#if os(iOS)
    import SwiftUI

    enum NativeCameroonScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            backdrop(context, ink)
            for pleat in [
                [(153.0, 20.0), (152, 40), (150, 62), (148, 82)], [(158, 15), (157.6, 36), (157, 60), (156, 86)],
                [(163.6, 14), (164, 40), (163.6, 64), (165, 88)], [(171.4, 22), (173.6, 44), (174, 66), (178, 90)],
                [(181.6, 46), (183, 60), (186, 76), (191, 92)],
            ] { context.westAfricaLine(ink.deep, 1.4, pleat) }
            for face in [
                [(150.6, 30.0), (153, 25), (155, 33), (154, 45), (150.4, 41)],
                [(159.4, 27), (161, 22), (162.6, 30), (162, 40), (159.6, 36)],
                [(150.6, 60), (154.6, 56), (154, 68), (150, 72)],
            ] {
                context.westAfricaShape(ink.slope, face)
            }
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [
                    (52, 132), (72, 114), (96, 98), (116, 92), (134, 90), (148, 82), (170, 78), (192, 82), (212, 80),
                    (226, 76), (226, 132),
                ])
            context.westAfricaCurve(
                ink.westAfricaSand,
                [(60, 132), (80, 114), (100, 101), (122, 96), (148, 94), (156, 104), (130, 116), (110, 132)])
            context.westAfricaFoliage(ink, [(140, 92, 4), (148, 89, 4.6), (196, 86, 4.6), (205, 85, 5)])
        }

        private static func backdrop(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaCurve(
                ink.stone,
                [
                    (92, 112), (98, 84), (101, 62), (105, 52), (108, 58), (110, 66), (113, 58), (117, 47), (121, 54),
                    (124, 68),
                    (129, 82), (136, 112),
                ])
            context.westAfricaCurve(
                ink.slope, [(117, 47), (121, 54), (124, 68), (129, 82), (134, 98), (120, 98), (119, 74)])
            context.westAfricaShape(
                ink.stone, [(200, 84), (203, 58), (206, 42), (211, 36), (216, 40), (220, 38), (220, 84)])
            context.westAfricaShape(ink.slope, [(212, 84), (213, 60), (216, 40), (220, 38), (220, 84)])
            context.westAfricaCurve(
                ink.mid,
                [
                    (140, 96), (145, 78), (148, 60), (149, 42), (150, 26), (153, 16), (159, 11), (166, 11), (172, 16),
                    (175, 28),
                    (177, 40), (182, 42), (188, 47), (191, 60), (195, 76), (204, 96),
                ])
            context.westAfricaCurve(
                ink.ridge,
                [
                    (166, 11), (172, 16), (175, 28), (177, 40), (182, 42), (188, 47), (191, 60), (195, 76), (204, 96),
                    (172, 96),
                    (170, 66), (169, 36),
                ])
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(38, 134), (62, 120), (90, 111), (130, 107), (180, 105), (226, 102), (226, 134)])
            let stones = (ink.westAfricaClay, ink.westAfricaClayShade)
            context.westAfricaHut(ink, .westAfrica(118, 76, 26, 36), wall: stones)
            context.westAfricaHut(ink, .westAfrica(192, 68, 28, 40), wall: stones)
            context.westAfricaHut(ink, .westAfrica(138, 76, 34, 44), wall: stones)
            context.westAfricaHut(ink, .westAfrica(170, 78, 30, 40), wall: stones)
            context.westAfricaDots(
                ink.westAfricaClayShade,
                [
                    (122.6, 102, 0.9), (126, 106, 0.9), (145, 106, 1), (147, 112, 1), (150, 116, 1), (177, 105, 1),
                    (178, 112, 1),
                ])
            for stone in 0..<13 {
                let left = 112 + Double(stone) * 8.6, size = 7.4 + Double(stone * 5 % 3) * 0.9
                context.westAfricaOval(stone.isMultiple(of: 2) ? ink.stone : ink.slope, left, 119, size, 6)
                context.westAfricaOval(
                    stone.isMultiple(of: 3) ? ink.slope : ink.stone, left + 3.6, 115.4, size - 1.6, 5)
            }
        }

        static let field: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(24, 135), (56, 126), (96, 122.6), (150, 123.6), (226, 121), (226, 136)])
            context.westAfricaCurve(ink.leaf, [(130, 135), (156, 126.6), (190, 125), (226, 125), (226, 136)])
            for (left, height) in [(196.0, 19.0), (202, 24), (208, 21), (214, 26), (219, 22)] {
                context.westAfricaLine(ink.leaf, 1.3, [(left, 130), (left + 0.6, 130 - height)])
                context.westAfricaShape(
                    ink.westAfricaForest,
                    [(left, 122), (left - 5, 115), (left + 0.6, 118.4), (left + 5.4, 112), (left + 1, 122)])
                context.westAfricaOval(ink.accent, left - 1.2, 125 - height, 3.6, 7)
            }
            context.westAfricaGrass(ink.westAfricaForest, [(128, 130, 6), (160, 129.6, 7), (182, 130, 6)])
            context.ground(ink)
        }

        static let zebu: NativeCountryTravel = { context, ink, travel in
            cattle(context.westAfricaLocal(3 + 44 * travel, 129, scale: 0.56), ink, travel + 0.03, horn: 0.4)
            cattle(context.westAfricaLocal(27 + 45 * travel, 129, scale: 0.94), ink, travel, horn: 1)
        }

        private static func cattle(_ cow: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double, horn: Double) {
            let coat = ink.westAfricaClayShade, dark = ink.westAfricaHide
            cow.westAfricaLine(dark, 1.2, [(4, -21), (1.4, -16), (1.8, -8)])
            cow.westAfricaOval(dark, 0.6, -9, 2.6, 4.4)
            cow.westAfricaWalk(dark, hoof: ink.ground, [(10.6, -11, 2.4), (30, -11, -0.9)], width: 2.8, travel)
            cow.westAfricaCurve(
                coat,
                [
                    (3, -17), (4.6, -22), (11, -23), (19, -22.4), (22.6, -25), (25, -29.6), (28.6, -30), (30.4, -25.6),
                    (35, -25),
                    (39, -27), (40, -21), (37, -14), (32, -9.4), (22, -10), (11, -10.4), (5, -11.6),
                ])
            cow.westAfricaCurve(dark, [(34, -18), (38, -20), (37.4, -13), (33, -7), (30.6, -10)])
            cow.westAfricaCurve(ink.westAfricaClay, [(7, -20.6), (13, -21.6), (18, -20.6), (14, -18.4), (9, -18)])
            cow.westAfricaWalk(coat, hoof: ink.ground, [(7.4, -14, -0.8), (32, -13, 0.8)], width: 3.2, travel)
            for (first, second, third) in [(43.4, 48.0, 46.4), (38.6, 33.4, 35)] {
                let rise = horn
                cow.westAfricaCurve(
                    ink.westAfricaThatch,
                    [
                        (first - 1.2, -28), (second - 1, -29 - 6 * rise), (second - 0.8, -29 - 12 * rise),
                        (third, -29 - 18 * rise),
                        (second + 1, -29 - 12 * rise), (second + 1.2, -29 - 6 * rise), (first + 1.2, -28),
                    ])
            }
            cow.westAfricaCurve(
                coat, [(37.6, -28), (42, -30), (45.4, -27), (49, -20), (47.6, -17), (43.6, -18), (39, -21)])
            cow.westAfricaCurve(dark, [(46.6, -21.4), (49.4, -19.6), (48, -16.8), (45, -17.6)])
            cow.westAfricaCurve(dark, [(38.4, -27), (34, -28), (31.8, -25.6), (35.6, -24.6)])
            cow.westAfricaDots(ink.ground, [(43.6, -25, 0.9)])
        }
    }
#endif
