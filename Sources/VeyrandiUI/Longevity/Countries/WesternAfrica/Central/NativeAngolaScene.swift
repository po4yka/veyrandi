#if os(iOS)
    import SwiftUI

    enum NativeAngolaScene {
        static let falls: NativeCountryDrawing = { context, ink in
            context.westAfricaFoliage(
                ink,
                [
                    (103, 49, 6), (113, 45, 8), (125, 42, 7), (136, 38, 9), (149, 36, 7), (160, 31, 9), (174, 29, 8),
                    (187, 24, 10), (202, 22, 9), (216, 18, 10),
                ])
            context.westAfricaShape(
                ink.deep,
                [
                    (84, 116), (90, 74), (98, 51), (130, 43), (165, 35), (196, 28), (220, 24), (220, 116),
                ])
            context.westAfricaCurve(
                ink.mid, [(88, 116), (93, 76), (99, 52), (106, 52), (104, 80), (109, 116)])
            for (left, top, width, spread) in [
                (107.0, 50.0, 4.0, 1.5), (115, 48, 13, 1.2), (132, 45, 5, 1), (140, 42, 16, 1.4), (160, 40, 4, 1),
                (167, 36, 14, 1.6), (185, 33, 7, 1), (196, 30, 12, 1.4), (211, 27, 12, 1.2),
            ] {
                context.westAfricaShape(
                    ink.pale,
                    [
                        (left, top), (left + width, top - width * 0.22), (left + width + spread, 112),
                        (left - spread, 112),
                    ])
                for strand in 0..<max(1, Int(width / 4)) {
                    let start = left + 1.4 + Double(strand) * 3.9
                    context.westAfricaShape(
                        ink.stone,
                        [
                            (start, top + 5 + Double(strand % 2) * 8), (start + 1.1, top + 4 + Double(strand % 2) * 8),
                            (start + 1.7, 104), (start - 0.4, 104),
                        ])
                }
            }
            context.westAfricaFoliage(
                ink, [(130, 50, 3.4), (158.6, 44, 3.2), (183, 40, 3.6), (209.6, 36, 3), (131, 74, 2.6), (184, 68, 2.8)])
        }

        static let pool: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaForest,
                [(54, 131), (68, 112), (80, 92), (90, 66), (99, 50), (103, 62), (98, 92), (112, 131)])
            context.westAfricaCurve(
                ink.leaf, [(48, 131), (62, 114), (74, 97), (86, 72), (94, 58), (90, 84), (90, 131)])
            context.westAfricaFoliage(ink, [(72, 103, 5), (81, 89, 5), (88, 74, 4), (92, 96, 5)])
            context.westAfricaCurve(
                ink.haze,
                [
                    (98, 116), (101, 108), (108, 106), (118, 101), (132, 107), (146, 100), (160, 106), (176, 98),
                    (192, 105),
                    (208, 97), (226, 102), (226, 118), (150, 121),
                ])
            context.westAfricaShape(ink.mid, [(84, 131), (92, 114), (220, 111), (220, 131)])
            context.westAfricaCurve(
                ink.slope, [(92, 114), (130, 111.6), (180, 110.6), (224, 110), (224, 115), (170, 116.4), (120, 117)])
            context.westAfricaBoxes(
                ink.pale,
                [
                    .westAfrica(126, 119, 15, 0.9), .westAfrica(150, 122, 10, 0.9), .westAfrica(112, 123.6, 9, 0.9),
                    .westAfrica(171, 120, 12, 0.9),
                ])
        }

        static let bank: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(20, 133), (44, 124), (72, 118), (100, 119), (124, 125), (140, 133), (80, 136)])
            context.westAfricaCurve(ink.ridge, [(158, 132), (164, 124), (173, 121), (182, 125), (187, 132)])
            context.westAfricaCurve(ink.slope, [(161, 126), (166, 122.6), (172, 121.6), (171, 125), (165, 128)])
            context.westAfricaCurve(ink.ridge, [(184, 133), (190, 119), (203, 113), (224, 111), (224, 133)])
            context.westAfricaCurve(ink.slope, [(192, 119), (203, 114), (216, 112), (207, 118), (196, 122)])
            context.westAfricaPalm(203, base: 116, height: 42, lean: -6, ink)
            context.westAfricaPalm(213, base: 114, height: 58, lean: 2, ink)
            context.westAfricaFoliage(ink, [(196, 126, 6), (208, 123, 7), (219, 124, 7)])
            context.westAfricaGrass(ink.leaf, [(108, 129, 6), (118, 129.4, 5), (150, 130, 6), (182, 130, 5)])
            context.ground(ink)
        }

        static let antelope: NativeCountryTravel = { context, ink, travel in
            let sable = context.westAfricaLocal(8 + 62 * travel, 129)
            sable.westAfricaLine(ink.westAfricaHide, 1.1, [(2.4, -23), (0.4, -18), (0.8, -12)])
            sable.westAfricaOval(ink.deep, -0.6, -13, 2.6, 4.4)
            sable.westAfricaWalk(
                ink.deep, hoof: ink.ground, [(8.4, -14, 2.4), (27.4, -15, -0.9)], width: 2.7, travel)
            sable.westAfricaCurve(
                ink.westAfricaHide,
                [
                    (1.6, -22), (3.4, -26.4), (10, -27), (18, -27.6), (23, -30.6), (28, -32.4), (32, -37), (35, -37.4),
                    (36.4, -33), (33.6, -27), (31.4, -20.6), (28, -15), (21, -13.4), (13, -14.4), (7.4, -13), (3, -16),
                ])
            sable.westAfricaCurve(
                ink.pale, [(8, -14.6), (13, -15.6), (20, -14.8), (25, -14.8), (20, -13), (13, -13.4)])
            sable.westAfricaWalk(
                ink.westAfricaHide, hoof: ink.ground, [(5.4, -17, -0.8), (25.6, -17, 0.7)], width: 3.1, travel)
            for (left, top) in [(20.0, -28.6), (22.8, -30.4), (25.6, -31.8), (28.2, -33.6), (30.6, -36)] {
                sable.westAfricaShape(
                    ink.ground, [(left - 1.6, top + 1.6), (left - 2.4, top - 2.6), (left + 2.4, top - 0.4)])
            }
            sable.westAfricaCurve(
                ink.pale, [(33.4, -38), (37.4, -37), (43, -30.6), (42, -28.4), (38, -30), (34.4, -33.4)])
            sable.westAfricaShape(ink.westAfricaHide, [(34.4, -38.4), (37.4, -37.4), (42.6, -31.4), (40, -32.6)])
            sable.westAfricaShape(ink.westAfricaHide, [(34, -34.6), (37, -34.6), (40.4, -30.4), (37.4, -31.4)])
            sable.westAfricaOval(ink.ground, 41.4, -31, 1.7, 1.8)
            sable.westAfricaDots(ink.ground, [(36.6, -35.4, 0.6)])
            sable.westAfricaCurve(ink.westAfricaHide, [(33.6, -37), (30.4, -39.4), (28.4, -39.2), (31, -36.4)])
            for (shift, color) in [(1.6, ink.westAfricaThatchShade), (0.0, ink.accent)] {
                sable.westAfricaCurve(
                    color,
                    [
                        (33.6 + shift, -37.6), (34.4 + shift, -44), (32.6 + shift, -50), (27.6 + shift, -54.4),
                        (20.6 + shift, -55.6), (27 + shift, -52.8), (30.8 + shift, -48.6), (32 + shift, -43.6),
                        (31.4 + shift, -37.8),
                    ])
            }
        }
    }
#endif
