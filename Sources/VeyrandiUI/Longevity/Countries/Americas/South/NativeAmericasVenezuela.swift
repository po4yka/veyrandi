#if os(iOS)
    import SwiftUI

    enum NativeVenezuelaScene {
        static let tepui: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.haze, [(36, 132), (58, 108), (70, 88), (77, 77), (90, 72), (120, 72)])
            let light = ink.americasSand.mix(with: ink.stone, by: 0.3)
            let dark = ink.americasSandShade
            context.americasShape(
                light,
                [
                    (92, 118), (98, 92), (102, 70), (104, 48), (108, 39), (118, 35), (126, 36.6), (136, 31), (147, 32),
                    (152, 34.6), (160, 34.6), (165, 29), (178, 26), (192, 28), (204, 23), (222, 21), (222, 118),
                ])
            let folds: [NativeAmericasPoints] = [
                [(108, 39), (113, 37), (112, 58), (116, 80), (110, 100), (102, 100), (106, 70)],
                [(126, 36.6), (131, 34), (130, 52), (134, 72), (128, 92), (122, 92), (126, 62)],
                [(143, 32), (152, 34.6), (153, 58), (150, 84), (144, 92), (146, 60)],
                [(165, 29), (172, 27.4), (170, 50), (174, 78), (166, 94), (163, 70)],
                [(192, 28), (198, 25.4), (196, 48), (201, 70), (194, 94), (187, 94), (192, 60)],
                [(212, 22), (222, 21), (222, 94), (212, 94), (216, 58)],
            ]
            for fold in folds { context.americasShape(dark, fold) }
            for (left, top, width) in [
                (117.0, 52.0, 9.0), (115.0, 66.0, 7.0), (134.0, 46.0, 9.0), (136.0, 66.0, 8.0), (176.0, 40.0, 12.0),
                (178.0, 58.0, 10.0), (199.0, 40.0, 12.0), (203.0, 60.0, 10.0), (180.0, 74.0, 8.0),
            ] {
                context.americasBox(dark, left, top, width, 1.1)
            }
            rim(&context, ink)
        }

        private static func rim(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let left: [(Double, Double, Double)] = [
                (106.0, 40.0, 9.0), (112, 35, 10), (119, 31, 10), (127, 32, 10), (134, 27.6, 10), (142, 27, 10),
                (149, 29.6, 9),
            ]
            let right: [(Double, Double, Double)] = [
                (164.6, 28, 9), (171, 23.6, 10), (178.6, 21.6, 11), (187, 22.6, 11), (195, 22, 11), (203, 18.6, 11),
                (212, 17.4, 12), (221, 16.4, 12),
            ]
            context.americasFoliage(ink.leaf, ink.americasLeafShade, left)
            context.americasFoliage(ink.leaf, ink.americasLeafShade, right)
        }

        static let falls: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.pale,
                [
                    (154, 33.4), (159, 33.4), (160, 38), (160.4, 52), (161.6, 66), (163.4, 82), (166, 100), (148, 100),
                    (151.4, 82), (153, 66), (154, 50),
                ])
            for streak: NativeAmericasPoints in [
                [(156, 38), (155.4, 56), (153.8, 74), (151.6, 92)],
                [(158.4, 44), (158.6, 60), (160.2, 78), (162.4, 94)],
                [(157, 58), (157, 74), (156.4, 92)],
            ] { context.americasBend(ink.slope, 0.9, streak) }
            context.americasBend(ink.pale, 1.3, [(148.6, 35), (147.6, 54), (148.2, 72), (146.6, 90)])
            context.americasFoliage(
                ink.pale, ink.haze, [(136, 88, 12), (145, 83, 15), (157, 80, 16), (169, 84, 15), (178, 89, 11)],
                floor: 104)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (52, 116, 9), (57, 111, 11), (66, 106, 14), (80, 99, 17), (95, 94, 18), (111, 91, 19),
                    (127, 91, 17),
                    (141, 94, 14), (153, 96, 13), (165, 95, 14), (177, 91, 16), (190, 88, 19), (207, 85, 21),
                    (222, 84, 20),
                ], floor: 124)
        }

        private static func cascade(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasSmooth(
                ink.pale,
                [
                    (155, 105), (160, 105), (160, 110), (164, 114), (163, 118), (170, 122), (174, 127), (140, 127),
                    (146, 122),
                    (153, 119), (152, 114), (156, 110), (155, 105),
                ])
            for thread: NativeAmericasPoints in [
                [(157.6, 107), (158, 111), (156, 115), (157.6, 119)], [(155, 119), (151, 122), (148, 126)],
                [(160.4, 117), (162, 121), (166, 125.6)], [(157.6, 121), (156.6, 126)],
            ] { context.americasBend(ink.slope, 1, thread) }
            context.americasStones(ink, [(142, 122, 11), (147, 115, 8), (160.6, 112, 8), (165, 120.6, 12)])
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (50, 115, 11), (60, 111, 14), (74, 109, 15), (90, 107, 17), (108, 106, 18), (126, 107, 17),
                    (140, 111, 14), (173, 111, 14), (188, 106, 17), (206, 103, 19), (222, 102, 18),
                ],
                floor: 126)
            context.americasShape(ink.mid, [(20, 132), (32, 123.6), (222, 123.6), (222, 132)])
            cascade(&context, ink)
            context.americasRipples(ink.pale, [(44, 126, 16), (96, 125.6, 20), (124, 127.4, 16), (178, 126, 18)])
            context.americasStones(ink, [(78, 128, 11), (90, 129, 8), (136, 129, 12), (172, 128.4, 9), (182, 129, 13)])
            moriche(&context, ink, foot: CGPoint(x: 210, y: 129), height: 56)
            moriche(&context, ink, foot: CGPoint(x: 198, y: 129), height: 38)
            context.americasGrass(ink.americasLeafLight, [(204, 129, 9), (217, 129, 11)])
            context.ground(ink)
        }

        private static func moriche(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, foot: CGPoint, height: Double
        ) {
            context.americasLine(ink.ridge, 2.4, [(foot.x, foot.y), (foot.x, foot.y - height)])
            context.americasLine(ink.stone, 0.8, [(foot.x - 0.7, foot.y), (foot.x - 0.7, foot.y - height)])
            let size = height * 0.22
            for (index, angle) in stride(from: -200.0, through: 20, by: 27.5).enumerated() {
                let turn = angle * .pi / 180, reach = size * (index % 2 == 0 ? 1.2 : 0.96)
                let hub = CGPoint(x: foot.x + cos(turn) * reach, y: foot.y - height + sin(turn) * reach)
                context.americasLine(ink.americasLeafShade, 0.9, [(foot.x, foot.y - height), (hub.x, hub.y)])
                let fan = context.americasPlaced(hub, turn: angle)
                fan.americasShape(
                    index % 2 == 0 ? ink.leaf : ink.americasLeafLight,
                    [
                        (-1, 0), (size * 0.1, -size * 0.42), (size * 0.34, -size * 0.3), (size * 0.5, -size * 0.34),
                        (size * 0.6, 0), (size * 0.5, size * 0.34), (size * 0.34, size * 0.3),
                        (size * 0.1, size * 0.42),
                    ])
            }
        }

        static let plane: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 40 + 30 * travel, y: 76 - 30 * travel + sin(travel * 9) * 1.4)
            let local = context.americasPlaced(place, scale: 1.12, turn: -8 + sin(travel * 9 + 1) * 3)
            local.americasShape(ink.stone, [(0, -7.4), (8, -8.6), (3, -12.4), (-1, -12)])
            local.americasShape(ink.roof, [(-24, -3), (-28, -13), (-23.6, -13), (-17, -4)])
            local.americasSmooth(
                ink.pale,
                [
                    (-26, -2.6), (-14, -4.6), (-7, -6.4), (0, -9), (7, -8), (11, -4.4), (17, -3), (17, 2), (8, 4),
                    (-6, 3.4), (-26, -0.6), (-26, -2.6),
                ])
            local.americasSmooth(
                ink.stone, [(-24, -0.8), (-6, 0.6), (16, 0.4), (16.6, 2), (8, 4), (-6, 3.4), (-24, -0.8)])
            local.americasShape(ink.roof, [(-22, -2.6), (-4, -2), (17, -1.6), (17, 0.2), (-4, 0.2), (-22, -1.2)])
            local.americasShape(ink.deep, [(-6.4, -5), (-5, -7), (-0.6, -8), (-0.6, -3.8), (-6, -3.8)])
            local.americasShape(ink.deep, [(0.8, -8), (6, -7.4), (9.6, -4), (0.8, -3.8)])
            local.americasShape(ink.americasSandShade, [(-27, -3), (-29, -4.4), (-19, -4), (-19, -2.4)])
            local.americasLine(ink.ridge, 1.1, [(4, 2), (-1.4, -9)])
            local.americasShape(ink.roof, [(-7, -9), (9, -10.4), (10, -8.6), (-6, -7)])
            local.americasShape(ink.roof, [(-7, -9), (-3, -10.8), (9, -10.4), (10, -8.6)])
            for left in [-1.0, 11.0] {
                local.americasLine(ink.ridge, 1.1, [(left + 1, 2.4), (left, 6)])
                local.disc(CGPoint(x: left, y: 6.6), 2, ink.deep)
                local.disc(CGPoint(x: left, y: 6.6), 0.8, ink.stone)
            }
            local.americasShape(ink.ridge, [(17, -3), (20, -0.6), (17, 1.8)])
            let blade = 6.6 * cos(travel * 90)
            local.americasLine(ink.ridge, 1.2, [(19, -0.6 - blade), (19, -0.6 + blade)])
        }
    }
#endif
