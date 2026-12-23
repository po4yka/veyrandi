#if os(iOS)
    import SwiftUI

    enum NativeArgentinaScene {
        static let massif: NativeCountryDrawing = { context, ink in
            let light = ink.americasSand, dark = ink.americasSandShade
            let towers: [(NativeAmericasPoints, NativeAmericasPoints)] = [
                (
                    [(80, 96), (84, 78), (88, 66), (91, 74), (95, 88), (97, 98)],
                    [(88, 66), (91, 74), (95, 88), (97, 98), (89, 98), (90, 82)]
                ),
                (
                    [(92, 96), (97, 74), (101, 60), (104, 57), (106, 68), (110, 82), (112, 98)],
                    [(104, 57), (106, 68), (110, 82), (112, 98), (103, 98), (105, 80), (102, 68)]
                ),
                (
                    [
                        (106, 96), (111, 70), (115, 50), (118, 37), (121, 34), (124, 46), (129, 62), (134, 80),
                        (136, 96),
                    ],
                    [(121, 34), (124, 46), (129, 62), (134, 80), (136, 96), (122, 96), (124, 76), (120, 58)]
                ),
                (
                    [(178, 96), (181, 66), (184, 53), (190, 51), (195, 58), (199, 74), (204, 96)],
                    [(190, 51), (195, 58), (199, 74), (204, 96), (190, 96), (192, 74), (188, 62)]
                ),
                (
                    [(198, 96), (203, 74), (208, 63), (212, 70), (218, 84), (224, 94), (224, 98)],
                    [(208, 63), (212, 70), (218, 84), (224, 94), (224, 98), (210, 98), (211, 82)]
                ),
            ]
            for (face, shade) in towers {
                context.americasShape(light, face)
                context.americasShape(dark, shade)
            }
            fitzRoy(&context, ink, light: light, dark: dark)
        }

        private static func fitzRoy(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, light: Color, dark: Color
        ) {
            context.americasShape(
                light,
                [
                    (128, 98), (131, 76), (134, 60), (136, 45), (140, 32), (144, 22), (149, 15), (156, 12), (163, 15),
                    (167, 24), (170, 38), (174, 52), (178, 68), (184, 84), (188, 98),
                ])
            context.americasShape(
                dark,
                [
                    (156, 12), (163, 15), (167, 24), (170, 38), (174, 52), (178, 68), (184, 84), (188, 98), (162, 98),
                    (164, 78), (158, 62), (161, 44), (156, 28),
                ])
            let folds: [(Color, NativeAmericasPoints)] = [
                (ink.roof, [(144, 24), (148, 18), (147, 34), (143, 48), (141, 40)]),
                (ink.roof, [(150, 40), (154, 34), (153, 56), (149, 72), (147, 58)]),
                (ink.roof, [(137, 56), (141, 52), (140, 70), (136, 86), (133, 78)]),
                (light, [(162, 26), (165, 32), (166, 48), (162, 40)]),
                (light, [(170, 58), (174, 70), (176, 86), (170, 76)]),
                (
                    ink.pale,
                    [
                        (139, 76), (145, 70), (152, 78), (158, 72), (166, 82), (172, 80), (180, 92), (180, 100),
                        (132, 100),
                    ]
                ),
                (ink.pale, [(147, 20), (152, 15), (156, 14), (153, 20)]),
                (ink.pale, [(167, 26), (171, 42), (174, 54), (170, 48)]),
                (ink.pale, [(113, 74), (117, 68), (121, 78), (120, 90), (111, 90)]),
                (ink.pale, [(183, 74), (188, 70), (191, 82), (182, 90)]),
            ]
            for (color, fold) in folds { context.americasShape(color, fold) }
        }

        static let glacier: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.pale,
                [
                    (52, 118), (66, 104), (78, 97), (84, 90), (90, 94), (98, 88), (107, 93), (116, 86), (126, 93),
                    (136, 87),
                    (148, 92), (160, 87), (172, 93), (184, 86), (196, 92), (208, 88), (222, 94), (222, 122), (52, 122),
                ])
            let folds: [NativeAmericasPoints] = [
                [(84, 90), (90, 94), (94, 104), (84, 112), (80, 102)],
                [(116, 86), (126, 93), (128, 106), (118, 110), (114, 98)],
                [(148, 92), (156, 89), (164, 104), (154, 112), (146, 104)],
                [(184, 86), (196, 92), (200, 106), (190, 110), (182, 98)],
                [(208, 88), (222, 94), (222, 112), (212, 106)],
            ]
            for fold in folds { context.americasShape(ink.stone, fold) }
            for (left, top) in [
                (98.0, 100.0), (104.0, 104.0), (134.0, 100.0), (138.0, 105.0), (170.0, 100.0), (174.0, 105.0),
            ] {
                context.americasLine(ink.slope, 1, [(left, top), (left + 6, top + 3), (left + 9, top + 7)])
            }
            context.americasShape(
                ink.mid,
                [
                    (34, 124), (48, 114), (60, 108), (72, 104), (84, 107), (98, 114), (116, 116), (130, 110),
                    (142, 106),
                    (154, 108), (168, 115), (184, 110), (200, 106), (222, 109), (222, 126), (34, 126),
                ])
            for rock: NativeAmericasPoints in [
                [(72, 104), (84, 107), (98, 114), (98, 124), (80, 124), (76, 112)],
                [(142, 106), (154, 108), (168, 115), (168, 124), (150, 124), (146, 114)],
                [(200, 106), (222, 109), (222, 124), (206, 124)],
            ] { context.americasShape(ink.ridge, rock) }
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.leaf.mix(with: ink.slope, by: 0.6), [(20, 132), (34, 118), (222, 118), (222, 132)])
            context.americasShape(
                ink.leaf.mix(with: ink.slope, by: 0.36), [(20, 132), (26, 126), (222, 122), (222, 132)])
            context.americasRipples(
                ink.pale, [(46, 121, 18), (92, 123, 24), (136, 121, 14), (68, 127, 14), (124, 127, 20)])
            context.americasLand(ink.ridge, [(150, 132), (166, 126), (188, 121), (222, 117)])
            context.americasStones(ink, [(40, 129, 9), (140, 129, 13), (152, 129, 9), (172, 126, 8)])
            for (center, base, height) in [(178.0, 126.0, 26.0), (195.0, 124.0, 35.0), (211.0, 121.0, 30.0)] {
                context.americasTree(ink, center, base: base, height: height)
            }
            context.americasGrass(ink.americasLeafLight, [(166, 129, 6), (186, 129, 6), (203, 128, 7)])
            context.ground(ink)
        }

        static let condor: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 40 + 40 * travel, y: 82 - 51 * travel + sin(travel * 8) * 2)
            let local = context.americasPlaced(place, scale: 1.05, turn: -9 + sin(travel * 10) * 5)
            let flex = sin(travel * 20) * 5
            wing(local.americasPlaced(CGPoint(x: 3, y: -1), turn: flex), ink)
            var mirrored = local.americasPlaced(CGPoint(x: -3, y: -1), turn: -flex)
            mirrored.scaleBy(x: -1, y: 1)
            wing(mirrored, ink)
            local.americasShape(ink.deep, [(-2.6, 5), (2.6, 5), (5.6, 13), (2, 12), (0, 13.6), (-2, 12), (-5.6, 13)])
            local.americasBlob(ink.deep, [(-3.6, -3), (0, -5), (3.6, -3), (4, 3), (0, 8.6), (-4, 3)])
            local.americasOval(ink.pale, -3, -6.4, 6, 3.6)
            local.americasOval(ink.roof, -1.7, -10.4, 3.4, 5)
            local.americasShape(ink.haze, [(-0.8, -10), (0.8, -10), (0, -12.4)])
        }

        private static func wing(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(
                ink.deep,
                [
                    (-2, -2), (6, -5), (14, -7.4), (21, -8), (28, -11.6), (25.6, -8.2), (31, -9.4), (27, -5.8),
                    (32, -5.6),
                    (27.4, -3), (31, -1.6), (26, -0.8), (28.4, 1.4), (22, 1), (14, 3), (6, 4), (0, 4),
                ])
            context.americasShape(ink.pale, [(3, -1.2), (10, -3), (19, -3.6), (22, -1), (14, 1), (5, 2)])
            for start in [9.6, 15.4] {
                context.americasLine(
                    ink.ridge, 0.7, [(start, -2.4 - (start - 6) * 0.06), (start + 0.8, 1.6 - (start - 6) * 0.06)])
            }
        }
    }
#endif
