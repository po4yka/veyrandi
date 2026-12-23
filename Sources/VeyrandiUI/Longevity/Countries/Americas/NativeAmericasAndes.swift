#if os(iOS)
    import SwiftUI

    enum NativeArgentinaScene {
        static let massif: NativeCountryDrawing = { context, ink in
            let dawn = ink.roof.mix(with: ink.pale, by: 0.5), dusk = ink.roof.mix(with: ink.mid, by: 0.45)
            context.americasShape(
                ink.slope,
                [
                    (24, 132), (52, 106), (70, 96), (80, 82), (86, 62), (91, 74), (97, 58), (104, 70), (116, 34),
                    (124, 56), (133, 28), (141, 13), (150, 9), (159, 15), (165, 36), (171, 54), (178, 43), (188, 44),
                    (194, 60), (201, 52), (208, 66), (220, 78), (220, 132),
                ])
            for tower: NativeAmericasPoints in [
                [(86, 62), (91, 74), (92, 84), (80, 84), (80, 82)],
                [(97, 58), (104, 70), (104, 82), (92, 80), (92, 72)],
                [(116, 34), (124, 56), (124, 80), (106, 78), (104, 70)],
                [(133, 28), (141, 13), (150, 9), (159, 15), (165, 36), (171, 54), (172, 78), (126, 78), (124, 56)],
                [(178, 43), (188, 44), (194, 60), (194, 78), (173, 78), (171, 54)],
                [(201, 52), (208, 66), (209, 80), (195, 80), (194, 60)],
            ] { context.americasShape(dawn, tower) }
            for shade: NativeAmericasPoints in [
                [(86, 62), (91, 74), (92, 84), (87, 82)], [(97, 58), (104, 70), (104, 82), (98, 80)],
                [(116, 34), (124, 56), (124, 80), (117, 74), (119, 58)],
                [(150, 9), (159, 15), (165, 36), (171, 54), (172, 78), (154, 78), (157, 56), (151, 38), (154, 24)],
                [(188, 44), (194, 60), (194, 78), (185, 78), (184, 58)], [(201, 52), (208, 66), (209, 80), (202, 78)],
            ] { context.americasShape(dusk, shade) }
            context.americasShape(
                ink.pale,
                [
                    (52, 106), (70, 96), (80, 82), (88, 78), (95, 84), (104, 75), (112, 82), (124, 70), (132, 82),
                    (143, 70), (150, 80), (160, 74), (171, 66), (180, 80), (194, 70), (206, 80), (220, 78), (220, 102),
                    (200, 108), (184, 106), (170, 108), (150, 106), (134, 108), (116, 94), (98, 106), (82, 96),
                    (66, 106),
                ])
        }

        static let glacier: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.ridge, [(34, 132), (62, 112), (92, 104), (124, 110), (160, 112), (220, 112)])
            context.americasShape(
                ink.pale,
                [
                    (112, 122), (113, 108), (118, 104), (122, 107), (127, 101), (132, 105), (138, 99), (143, 103),
                    (150, 96), (156, 101), (163, 94), (170, 99), (178, 92), (186, 97), (195, 90), (204, 95), (213, 89),
                    (220, 92), (220, 122),
                ])
            for (left, top, width) in [
                (118.0, 106.0, 4.0), (127.0, 103.0, 5.0), (138.0, 101.0, 5.0), (150.0, 98.0, 6.0), (163.0, 96.0, 6.0),
                (178.0, 95.0, 7.0), (195.0, 92.0, 8.0), (213.0, 91.0, 7.0),
            ] {
                context.americasShape(
                    ink.stone, [(left, top), (left + width, top + 4), (left + width - 2, 122), (left + 1, 122)])
            }
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 26, ink)
            for (left, width, height) in [(66.0, 18.0, 8.0), (92.0, 10.0, 5.0)] {
                context.americasShape(
                    ink.pale,
                    [
                        (left, 124), (left + width * 0.25, 124 - height * 0.7), (left + width * 0.5, 124 - height),
                        (left + width * 0.8, 124 - height * 0.4), (left + width, 124),
                    ])
                context.americasShape(
                    ink.stone,
                    [
                        (left + width * 0.5, 124 - height), (left + width * 0.8, 124 - height * 0.4),
                        (left + width, 124), (left + width * 0.6, 124),
                    ])
            }
            for (center, base, height) in [(190.0, 130.0, 20.0), (202.0, 131.0, 28.0), (214.0, 131.0, 22.0)] {
                context.tree(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        static func condor(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.americasPlaced(
                CGPoint(x: 52 + 32 * travel, y: 78 - 48 * travel), scale: 0.9, turn: -8 + 6 * sin(travel * 7))
            for side in [-1.0, 1] {
                bird.americasShape(
                    ink.ridge,
                    [
                        (0, -2), (side * 9, -5), (side * 17, -4), (side * 24, -7), (side * 21, -3), (side * 25, -3.5),
                        (side * 20.5, -0.5), (side * 24, 0), (side * 18, 1.6), (side * 9, 2), (0, 4),
                    ])
                bird.americasShape(
                    ink.stone, [(side * 5, -1.4), (side * 16, -2), (side * 16.5, 0.6), (side * 8, 1)])
            }
            bird.americasShape(ink.ridge, [(-2.2, 2), (2.2, 2), (3.4, 9), (-3.4, 9)])
            bird.americasOval(ink.ridge, -2.6, -3, 5.2, 8)
            bird.americasOval(ink.pale, -2, -4.2, 4, 2.6)
            bird.americasOval(ink.accent, -1.3, -6.4, 2.6, 3.2)
        }
    }

    enum NativeBoliviaScene {
        static let illimani: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.slope,
                [
                    (20, 132), (58, 98), (76, 84), (94, 62), (106, 42), (116, 34), (126, 44), (136, 40), (148, 20),
                    (157, 15), (166, 24), (176, 40), (186, 34), (194, 30), (204, 42), (220, 60), (220, 132),
                ])
            context.americasShape(
                ink.pale,
                [
                    (84, 74), (94, 62), (106, 42), (116, 34), (126, 44), (136, 40), (148, 20), (157, 15), (166, 24),
                    (176, 40), (186, 34), (194, 30), (204, 42), (220, 60), (220, 80), (208, 72), (200, 84), (190, 70),
                    (180, 82), (170, 68), (160, 86), (150, 72), (138, 84), (130, 70), (118, 82), (108, 68), (98, 80),
                    (92, 70),
                ])
            for shade: NativeAmericasPoints in [
                [(116, 34), (126, 44), (130, 58), (130, 70), (118, 82), (122, 62), (114, 48)],
                [
                    (157, 15), (166, 24), (176, 40), (180, 82), (170, 68), (160, 86), (165, 60), (156, 44), (161, 30),
                ],
                [(194, 30), (204, 42), (220, 60), (220, 80), (208, 72), (200, 84), (203, 62), (194, 48)],
            ] { context.americasShape(ink.stone, shade) }
            context.americasLand(ink.mid, [(30, 132), (70, 104), (104, 92), (150, 96), (190, 84), (220, 82)])
        }

        static let island: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.ridge, [(96, 132), (120, 108), (150, 96), (186, 82), (220, 80)])
            for (left, top) in [(126.0, 110.0), (144.0, 103.0), (162.0, 96.0)] {
                context.americasPill(ink.leaf, left, top, 220 - left + 20, 2.6)
            }
            for (left, top, width) in [(146.0, 97.0, 17.0), (170.0, 87.0, 20.0), (198.0, 81.0, 18.0)] {
                let front = CGRect(x: left, y: top, width: width, height: 12)
                context.wall(front, ink)
                context.gable(front, height: 7, ink.roof)
                context.americasBox(ink.deep, left + 3, top + 4, 3, 3.4)
                context.americasBox(ink.deep, left + width - 7, top + 5, 3.4, 7)
            }
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.water(top: 110, from: 22, ink)
            for (left, count) in [(56.0, 5), (164.0, 9), (194.0, 8)] {
                for blade in 0..<count {
                    let foot = left + Double(blade) * 3, height = 14 + 6 * sin(Double(blade) * 2.1 + left)
                    context.americasShape(
                        ink.leaf,
                        [(foot - 0.9, 130), (foot + Double(blade - count / 2) * 0.7, 130 - height), (foot + 0.9, 130)])
                }
            }
            context.ground(ink)
        }

        static func reedBoat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.americasPlaced(CGPoint(x: 46 + 58 * travel, y: 125))
            boat.americasBox(ink.deep, 23.2, -37, 1.2, 32)
            boat.americasShape(ink.pale, [(13, -35), (34, -37), (36, -12), (12, -11)])
            boat.americasShape(ink.stone, [(28, -36.4), (34, -37), (36, -12), (29, -11.7)])
            boat.americasBlob(
                ink.accent,
                [
                    (-4, -17), (-3, -8), (6, 0), (22, 2), (40, 0), (50, -8), (52, -17), (47, -15), (42, -8), (30, -6),
                    (16, -6), (5, -8), (0, -15),
                ])
            for (left, top) in [(5.0, -5.4), (13.0, -5.8), (22.0, -5.6), (31.0, -5.6), (40.0, -5.4)] {
                boat.americasBox(ink.roof, left, top, 1.5, 6)
            }
        }
    }

    enum NativeChileScene {
        static let andes: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 84, y: 50), radius: 12, ink)
            context.americasShape(
                ink.slope,
                [
                    (30, 132), (60, 104), (78, 92), (96, 72), (108, 64), (118, 70), (128, 56), (138, 48), (146, 58),
                    (160, 80), (220, 90), (220, 132),
                ])
            context.americasShape(
                ink.pale,
                [
                    (87, 82), (96, 72), (108, 64), (118, 70), (128, 56), (138, 48), (146, 58), (154, 71), (145, 66),
                    (138, 72), (130, 68), (123, 80), (114, 74), (106, 80), (97, 78),
                ])
            context.americasLand(ink.ridge, [(80, 132), (100, 118), (126, 84), (146, 40), (172, 38), (220, 30)])
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let cream = ink.accent.mix(with: ink.pale, by: 0.55), rose = ink.roof.mix(with: ink.pale, by: 0.35)
            for (spot, color) in [
                (CGPoint(x: 196, y: 26), rose), (CGPoint(x: 176, y: 46), ink.pale), (CGPoint(x: 198, y: 52), cream),
                (CGPoint(x: 166, y: 70), rose), (CGPoint(x: 188, y: 76), ink.stone), (CGPoint(x: 208, y: 74), ink.roof),
                (CGPoint(x: 154, y: 94), ink.pale), (CGPoint(x: 176, y: 98), cream), (CGPoint(x: 199, y: 100), rose),
            ] { house(&context, ink, spot, color) }
            for (center, base, height) in [(190.0, 74.0, 16.0), (172.0, 98.0, 14.0), (218.0, 98.0, 18.0)] {
                context.cypress(center, base: base, height: height, ink)
            }
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ spot: CGPoint, _ color: Color
        ) {
            context.americasBox(color, spot.x, spot.y, 19, 26)
            context.americasBox(color.mix(with: ink.mid, by: 0.35), spot.x + 13, spot.y, 6, 26)
            context.americasShape(
                ink.deep,
                [(spot.x - 1.5, spot.y), (spot.x + 1, spot.y - 4), (spot.x + 18, spot.y - 4), (spot.x + 20.5, spot.y)])
            context.windows(
                CGRect(x: spot.x + 1.4, y: spot.y + 3, width: 11, height: 16), columns: 2, rows: 2, ink.deep)
        }

        static let harbor: NativeCountryDrawing = { context, ink in
            context.water(top: 119, from: 20, ink)
            for (left, color) in [(34.0, ink.roof), (62.0, ink.pale)] {
                context.americasShape(color, [(left, 120), (left + 18, 119), (left + 15, 125), (left + 3, 125)])
                context.americasBox(ink.ridge, left + 6, 110, 1, 10)
                context.americasBox(ink.stone, left + 9, 115, 5, 4.6)
            }
            context.americasShape(ink.deep, [(84, 132), (92, 120), (220, 120), (220, 132)])
            for (start, end) in [(CGPoint(x: 101, y: 119), CGPoint(x: 157, y: 43))] {
                context.americasLine(ink.deep, 7, [(start.x, start.y), (end.x, end.y)])
                for offset in [-2.0, 2] {
                    context.americasLine(ink.stone, 0.9, [(start.x + offset, start.y), (end.x + offset, end.y)])
                }
            }
            for (left, top, width) in [(88.0, 108.0, 18.0), (150.0, 27.0, 22.0)] {
                context.wall(CGRect(x: left, y: top, width: width, height: 14), ink)
                context.gable(CGRect(x: left, y: top, width: width, height: 14), height: 7, ink.roof)
                context.arches(CGRect(x: left + 2, y: top + 4, width: width - 4, height: 10), count: 2, ink.deep)
            }
            context.ground(ink)
        }

        static func funicular(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let car = context.americasPlaced(CGPoint(x: 110 + 34 * travel, y: 106.8 - 46.2 * travel))
            car.americasShape(ink.deep, [(-9, 2), (9, 2), (9, 4), (-3, 13), (-6, 13)])
            car.americasBox(ink.accent, -10, -10, 20, 12)
            car.americasBox(ink.pale, -10, -12, 20, 2.4)
            car.windows(CGRect(x: -9, y: -9, width: 18, height: 7), columns: 3, rows: 1, ink.deep)
        }
    }
#endif
