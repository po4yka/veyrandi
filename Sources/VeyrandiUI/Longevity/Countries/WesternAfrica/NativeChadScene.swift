#if os(iOS)
    import SwiftUI

    enum NativeChadScene {
        static let desert: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 152, y: 66), radius: 12, ink)
            context.westAfricaCurve(
                ink.westAfricaSand,
                [(36, 134), (58, 117), (82, 107), (110, 104), (140, 100), (170, 100), (226, 98), (226, 134)])
            for (left, top) in [(140.0, 92.0), (150, 95), (159, 90)] {
                context.westAfricaShape(
                    ink.westAfricaClay,
                    [
                        (left, 106), (left + 0.8, top + 2), (left + 2, top), (left + 6, top), (left + 7, top + 3),
                        (left + 8, 106),
                    ])
                context.westAfricaShape(
                    ink.roof, [(left + 5, 106), (left + 5, top), (left + 6, top), (left + 7, top + 3), (left + 8, 106)])
            }
        }

        static let arch: NativeCountryDrawing = { context, ink in
            var stone = context
            stone.clip(to: .polygon(outline))
            strata(stone, ink)
            for crack in [
                [(116.0, 30.0), (114, 44), (116, 58), (113, 72)], [(120, 80), (118, 96), (120, 110)],
                [(192, 42), (194, 60), (191, 76), (194, 96)], [(148, 16), (146, 24), (149, 29)],
            ] {
                context.westAfricaLine(ink.westAfricaHide, 0.9, crack)
            }
            context.westAfricaCurve(
                ink.westAfricaHide,
                [
                    (168, 122), (172, 105), (169.6, 88), (171.6, 72), (166, 57), (158, 46), (149, 41), (158, 43),
                    (170, 55), (175, 72), (173.4, 88), (176, 104), (175, 122),
                ])
        }

        private static let outline: [(Double, Double)] = [
            (103, 122), (107, 100), (106, 84), (109, 66), (107, 52), (111, 40), (110, 31), (117, 22), (128, 17),
            (142, 13), (160, 11), (178, 12),
            (196, 10), (210, 14), (220, 13), (220, 122), (171, 122), (174, 104), (171, 88), (173, 72), (168, 56),
            (160, 45), (149, 40), (140, 43), (134, 53),
            (133, 68), (135, 84), (132, 100), (135, 122),
        ]

        private static func strata(_ stone: GraphicsContext, _ ink: NativeCountryInk) {
            let lit = ink.roof, dark = ink.westAfricaClayShade
            stone.westAfricaBox(dark, 98, 6, 126, 118)
            stone.westAfricaShape(
                lit,
                [
                    (98, 124), (98, 6), (182, 6), (186, 16), (179, 26), (166, 31), (150, 30), (138, 33), (128, 42),
                    (125, 56), (126, 72), (124, 90),
                    (126, 106), (124, 124),
                ])
            stone.westAfricaShape(
                lit,
                [
                    (180, 124), (183, 104), (179, 88), (182, 70), (178, 52), (184, 40), (196, 34), (208, 38), (206, 56),
                    (210, 74), (206, 92), (210, 124),
                ])
            for (top, right) in [
                (28.0, 224.0), (40, 132), (52, 128), (64, 126.4), (77, 126.6), (91, 125), (104, 126.6), (115, 125.6),
            ] {
                stone.westAfricaLine(
                    ink.westAfricaClay, 1.3, [(96, top - 0.6), ((96 + right) / 2, top + 1.2), (right, top - 0.8)])
            }
            for (top, left) in [(42.0, 178.0), (54, 178.6), (66, 180.6), (80, 180.4), (94, 180), (108, 182.4)] {
                stone.westAfricaLine(dark, 1.4, [(left, top), ((left + 220) / 2, top + 1.6), (226, top)])
                stone.westAfricaLine(
                    ink.westAfricaClay, 0.9, [(left + 2, top + 3), ((left + 208) / 2, top + 4.4), (207, top + 3.4)])
            }
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(24, 135), (50, 126), (84, 120), (120, 118.6), (160, 116.4), (196, 119), (226, 116), (226, 136)])
            context.westAfricaCurve(
                ink.westAfricaSand, [(70, 135), (110, 124.4), (150, 122), (190, 125), (226, 122), (226, 136)])
            for (left, base, size) in [(128.0, 123.0, 1.0), (140, 124.4, 0.6), (184, 122, 0.8), (208, 127, 1.2)] {
                let block = context.westAfricaLocal(left, base, scale: size)
                block.westAfricaShape(ink.westAfricaClayShade, [(-7, 1), (-6, -5), (-1, -8), (5, -6), (8, 1)])
                block.westAfricaShape(ink.westAfricaClay, [(-7, 1), (-6, -5), (-1, -8), (0.6, -3), (0, 1)])
            }
            context.westAfricaLine(ink.westAfricaThatchShade, 1.8, [(164, 124), (163, 114), (166, 106)])
            context.westAfricaLine(ink.westAfricaThatchShade, 1.1, [(163.4, 114), (158, 107)])
            context.westAfricaFoliage(ink, [(157, 105, 4.6), (166, 102, 5), (173, 106, 4)])
            context.westAfricaGrass(ink.westAfricaMeadow, [(116, 129.6, 6), (150, 130, 5), (192, 130, 6)])
            context.ground(ink)
        }

        static let oryx: NativeCountryTravel = { context, ink, travel in
            let oryx = context.westAfricaLocal(11 + 42 * travel, 129, scale: 1.04)
            let coat = ink.pale, shade = ink.stone, rust = ink.westAfricaClayShade
            oryx.westAfricaLine(shade, 1.1, [(3, -22), (0.8, -17), (1, -12)])
            oryx.westAfricaOval(ink.westAfricaHide, -0.6, -12.6, 2.6, 5)
            oryx.westAfricaWalk(shade, hoof: ink.ground, [(9, -13.6, 2.4), (28.4, -14, -0.9)], width: 2.5, travel)
            oryx.westAfricaCurve(
                coat,
                [
                    (2, -20), (3.4, -24.6), (9, -26), (17, -25.6), (24, -27.4), (29, -29), (33, -32.6), (36, -33),
                    (36, -28), (33, -21), (29, -14.6),
                    (21, -13), (12, -13.6), (6, -13.4), (2.6, -16),
                ])
            oryx.westAfricaCurve(shade, [(7, -14.4), (14, -15.4), (24, -15), (28, -15.4), (21, -12.6), (12, -13)])
            oryx.westAfricaCurve(
                rust,
                [
                    (24, -26.6), (29, -29), (33, -32.6), (36, -33), (36, -28), (33, -21), (29, -14.6), (25.4, -15),
                    (24, -20),
                ])
            oryx.westAfricaWalk(coat, hoof: ink.ground, [(6, -17, -0.8), (26.8, -16.6, 0.8)], width: 3, travel)
            for (shift, color) in [(1.6, ink.westAfricaHide), (0.0, ink.deep)] {
                oryx.westAfricaCurve(
                    color,
                    [
                        (34 + shift, -35), (32 + shift, -43), (26 + shift, -49.6), (17 + shift, -53.6),
                        (9 + shift, -54.4), (17 + shift, -52.2), (24.6 + shift, -47.8),
                        (29.8 + shift, -42), (32 + shift, -35),
                    ])
            }
            oryx.westAfricaCurve(coat, [(32.4, -33), (28.6, -35.4), (26.8, -34.8), (30, -32)])
            oryx.westAfricaCurve(
                coat, [(32.6, -35.4), (36, -36.4), (40, -32), (44, -26.4), (42.4, -24.6), (38, -26), (34, -29)])
            oryx.westAfricaCurve(rust, [(35.6, -35.4), (37.4, -34.6), (39, -29.6), (37.6, -27), (36.4, -30)])
            oryx.westAfricaShape(rust, [(38.4, -33), (40.4, -31), (43, -27.4), (41.6, -28)])
            oryx.westAfricaOval(ink.westAfricaHide, 42, -27, 2, 2.2)
            oryx.westAfricaDots(ink.ground, [(37.2, -32.4, 0.8)])
        }
    }
#endif
