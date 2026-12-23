#if os(iOS)
    import SwiftUI

    enum NativeBoliviaScene {
        static let cordillera: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.stone,
                [
                    (38, 116), (60, 94), (76, 80), (88, 66), (96, 54), (103, 45), (110, 38), (116, 42), (122, 52),
                    (128, 48), (134, 40), (141, 30), (147, 22), (153, 18), (160, 24), (167, 34), (174, 45), (180, 52),
                    (194, 40), (202, 48), (211, 58), (222, 66), (222, 116),
                ])
            let snow: [NativeAmericasPoints] = [
                [
                    (88, 66), (96, 54), (103, 45), (110, 38), (109, 50), (112, 60), (106, 72), (100, 66), (94, 78),
                    (90, 72), (80, 84), (76, 80),
                ],
                [
                    (122, 52), (128, 48), (134, 40), (141, 30), (147, 22), (153, 18), (151, 34), (155, 48), (149, 66),
                    (142, 58), (136, 74), (128, 64), (122, 72), (118, 62),
                ],
                [(180, 52), (187, 46), (194, 40), (193, 52), (196, 62), (190, 74), (184, 66), (178, 72), (174, 60)],
            ]
            for face in snow { context.americasShape(ink.pale, face) }
            let shade: [NativeAmericasPoints] = [
                [
                    (110, 38), (116, 42), (122, 52), (118, 62), (122, 72), (126, 84), (114, 84), (106, 72), (112, 60),
                    (109, 50),
                ],
                [
                    (153, 18), (160, 24), (167, 34), (174, 45), (180, 52), (174, 60), (178, 72), (170, 86), (158, 78),
                    (149, 66), (155, 48), (151, 34),
                ],
                [(194, 40), (202, 48), (211, 58), (222, 66), (222, 88), (208, 84), (198, 74), (196, 62), (193, 52)],
            ]
            for face in shade { context.americasShape(ink.slope, face) }
            for blue: NativeAmericasPoints in [
                [(114, 48), (117, 58), (114, 66), (119, 78), (112, 72)],
                [(160, 30), (166, 44), (163, 56), (170, 72), (161, 66), (158, 48)],
                [(200, 52), (206, 64), (204, 76), (199, 66)],
            ] { context.americasShape(ink.mid, blue) }
            context.americasCloud(ink.haze, 56, base: 50, width: 32)
            context.americasCloud(ink.haze, 176, base: 88, width: 40)
            context.americasLand(
                ink.mid, [(32, 120), (56, 107), (82, 98), (112, 96), (150, 100), (190, 96), (222, 92)], floor: 120)
        }

        static let island: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.ridge, [(108, 118), (126, 106), (146, 94), (168, 84), (192, 76), (222, 70)], floor: 118)
            for (start, top, lift) in [
                (122.0, 109.0, 3.0), (134.0, 101.0, 7.0), (150.0, 92.0, 9.0), (170.0, 83.0, 9.0),
            ] {
                context.americasLand(
                    ink.leaf,
                    [
                        (start, top + 2), (start + 16, top - 1.4), ((start + 222) / 2, top - lift * 0.5),
                        (222, top - lift),
                    ],
                    floor: top + 2)
                context.americasLine(ink.stone, 1.2, [(start, top + 2.4), (222, top + 2.4)])
                for stone in stride(from: start + 6, to: 218, by: 15) {
                    context.americasBox(ink.stone, stone, top + 4, 4, 1.2)
                }
            }
            house(&context, ink, left: 142, base: 110, width: 22)
            house(&context, ink, left: 173, base: 101, width: 23)
            house(&context, ink, left: 199, base: 90, width: 22)
            for (center, base, height) in [(135.0, 112.0, 20.0), (168.5, 108.0, 24.0), (197.0, 97.0, 26.0)] {
                context.americasCypress(ink, center, base: base, height: height, width: height * 0.34)
            }
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, base: Double, width: Double
        ) {
            let adobe = ink.americasSand
            context.americasBox(adobe, left, base - 12, width, 12)
            context.americasBox(ink.americasSandShade, left + width * 0.68, base - 12, width * 0.32, 12)
            context.americasBox(ink.stone, left, base - 2.4, width, 2.4)
            context.americasShape(
                ink.americasWood,
                [
                    (left - 2, base - 11), (left + 3, base - 19), (left + width - 3, base - 19),
                    (left + width + 2, base - 11),
                ])
            context.americasShape(
                ink.ridge,
                [
                    (left + width * 0.7, base - 11), (left + width * 0.66, base - 19), (left + width - 3, base - 19),
                    (left + width + 2, base - 11),
                ])
            for offset in [3.0, 7.0, 11.0] {
                context.americasLine(
                    ink.ridge, 0.8, [(left + offset + 1.6, base - 17.6), (left + offset, base - 12.4)])
            }
            context.americasBox(ink.deep, left + 3, base - 9, 3.6, 3.8)
            context.americasBox(ink.deep, left + 9.4, base - 8.6, 4, 8.6)
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.americasShape(ink.mid, [(20, 132), (34, 116), (222, 116), (222, 132)])
            context.americasShape(ink.ridge, [(104, 116), (222, 116), (222, 118.6), (118, 118.6)])
            context.americasRipples(
                ink.pale, [(44, 119, 18), (128, 122, 20), (84, 121, 12), (56, 126, 12), (150, 126, 16)])
            for (center, height) in [
                (162.0, 13.0), (168.0, 18.0), (174.0, 22.0), (181.0, 17.0), (188.0, 24.0), (195.0, 19.0), (202.0, 26.0),
                (209.0, 21.0), (216.0, 25.0), (52.0, 10.0), (58.0, 13.0),
            ] {
                context.americasGrass(ink.americasLeafLight, [(center, 130, height)])
                context.americasGrass(ink.leaf, [(center + 3, 130, height * 0.74)])
            }
            context.ground(ink)
        }

        static let reedBoat: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 26 + 48 * travel, y: 120.6 + sin(travel * 18) * 0.8)
            context.americasWake(ink, stern: CGPoint(x: place.x + 6, y: 124), bow: place.x + 47, travel: travel)
            let local = context.americasPlaced(place, turn: sin(travel * 18 + 1) * 1.6)
            let puff = 3 + sin(travel * 15) * 1.6
            local.americasBox(ink.deep, 25, -44, 1.6, 42)
            local.americasLine(ink.deep, 1.2, [(12, -40), (39, -42)])
            local.americasShape(
                ink.pale, [(13, -39.6), (38, -41.4), (39 + puff, -28), (37.6, -12), (12.4, -11), (11 + puff, -26)])
            local.americasShape(
                ink.stone, [(29, -40.8), (38, -41.4), (39 + puff, -28), (37.6, -12), (28, -11.6), (31 + puff, -26)])
            for row in 0..<4 {
                let top = -34.6 + Double(row) * 6
                local.americasLine(ink.slope, 0.8, [(12.6 + puff * 0.6, top + 0.8), (38 + puff * 0.7, top - 0.6)])
            }
            hull(local, ink)
        }

        private static func hull(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let straw = ink.accent.mix(with: ink.pale, by: 0.42), dark = ink.americasWood
            context.americasBlob(
                straw,
                [
                    (-7, -23), (-2.4, -22), (2.6, -10), (12, -6.4), (26, -6), (40, -6.4), (49.4, -10.4), (54, -22.4),
                    (58.8, -23.4), (57, -9), (48, 1.6), (36, 5), (16, 5), (4, 1.4), (-5, -8),
                ])
            context.americasBlob(
                straw.mix(with: dark, by: 0.55),
                [
                    (-3.6, -8), (4, -1.4), (16, 1.6), (36, 1.6), (48, -1.4), (55.6, -9), (48, 2.4), (36, 5.4),
                    (16, 5.4), (4, 2.2),
                ])
            for (tip, dip) in [(-18.0, -3.6), (-15.0, -0.8)] {
                context.americasBend(
                    dark, 0.8,
                    [(-4.8, tip), (2.8, dip - 3.8), (16, dip), (36, dip), (49.6, dip - 3.8), (56.4, tip)])
            }
            for (left, top) in [
                (0.6, -8.6), (7.0, -6.2), (14.0, -5.4), (21.0, -5.2), (28.0, -5.2), (35.0, -5.4), (42.0, -6.6),
                (48.4, -9.2),
            ] { context.americasLine(dark, 1.1, [(left, top), (left + 1.6, top + 9)]) }
            for (left, top) in [(-5.8, -18.6), (-4.2, -14.0), (53.2, -18.6), (52.0, -14.0)] {
                context.americasLine(dark, 1.1, [(left, top), (left + 4, top + (left < 0 ? -0.8 : 0.8))])
            }
        }
    }
#endif
