#if os(iOS)
    import SwiftUI

    enum NativeSalvadorScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 148, y: 33), radius: 11, ink)
            context.americasCloud(ink.haze, 74, base: 34, width: 34)
            context.americasShape(ink.mid, [(20, 132), (50, 90), (222, 90), (222, 132)])
            context.americasBox(ink.ridge, 50, 90, 172, 1.6)
            context.americasShape(
                ink.stone, [(150, 100), (160, 84), (168, 74), (180, 68), (196, 60), (222, 52), (222, 100)])
            context.americasShape(ink.slope, [(176, 100), (182, 82), (196, 74), (208, 66), (222, 62), (222, 100)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(172, 70, 12), (183, 64, 14), (197, 57, 16), (212, 50, 18), (222, 48, 18)], floor: 76)
            context.americasRipples(ink.slope, [(64, 96, 18), (98, 95, 14), (58, 104, 14), (90, 102, 20)])
        }

        static let stack: NativeCountryDrawing = { context, ink in
            let rock = ink.americasWood.mix(with: ink.mid, by: 0.42)
            let light = rock.mix(with: ink.pale, by: 0.4), dark = rock.mix(with: ink.deep, by: 0.5)
            context.americasShape(
                rock, [(80, 114), (84, 108), (90, 105.4), (97, 107), (104, 103), (112, 106), (120, 104), (124, 114)])
            context.americasShape(
                light, [(84, 108), (90, 105.4), (97, 107), (104, 103), (106, 106), (96, 110), (88, 110)])
            context.americasShape(
                rock,
                [
                    (118, 114), (120, 104), (117, 96), (120, 86), (118, 78), (124, 70), (132, 66), (140, 61), (152, 59),
                    (161, 62), (169, 66), (175, 74), (173, 84), (177, 94), (175, 104), (181, 114),
                ])
            rockFaces(&context, ink, rock)
            for crack: NativeAmericasPoints in [
                [(146, 78), (149, 88), (147, 96)], [(128, 90), (131, 100), (129, 108)],
            ] {
                context.americasLine(dark, 1.1, crack)
            }
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(143, 56, 7), (150, 53, 9), (158, 56.4, 8), (165, 61, 7)], floor: 63)
            context.americasPill(ink.pale, 112, 111.6, 74, 3.4)
            context.americasPill(ink.pale, 76, 111.4, 34, 2.6)
            for (left, top) in [(118.0, 107.6), (130.0, 108.6), (158.0, 108.0), (170.0, 107.0), (96.0, 108.6)] {
                context.americasFoliage(ink.pale, ink.haze, [(left, top, 7), (left + 5, top + 1.4, 6)], floor: 113)
            }
        }

        private static func rockFaces(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ rock: Color) {
            let light = rock.mix(with: ink.pale, by: 0.4), dark = rock.mix(with: ink.deep, by: 0.5)
            let faces: [(Color, NativeAmericasPoints)] = [
                (
                    dark,
                    [
                        (158, 62), (161, 62), (169, 66), (175, 74), (173, 84), (177, 94), (175, 104), (181, 114),
                        (156, 114), (160, 100), (154, 88), (160, 76),
                    ]
                ),
                (light, [(124, 70), (132, 66), (136, 72), (131, 82), (123, 84), (118, 78)]),
                (light, [(120, 86), (128, 88), (132, 98), (126, 106), (120, 104), (117, 96)]),
                (light, [(140, 61), (152, 59), (152, 68), (144, 76), (138, 70)]),
                (rock, [(164, 72), (170, 78), (168, 90), (162, 86)]),
                (rock, [(166, 96), (172, 100), (174, 110), (164, 110)]),
                (dark, [(138, 114), (140, 104), (146, 99), (151, 105), (152, 114)]),
                (dark, [(134, 80), (142, 84), (140, 94), (135, 90)]),
                (ink.pale, [(133, 66), (140, 61.4), (144, 60.6), (142, 70), (139, 66), (137, 76)]),
                (ink.pale, [(150, 60), (156, 60.8), (155, 72), (152, 66)]),
            ]
            for (color, face) in faces { context.americasShape(color, face) }
        }

        static let surf: NativeCountryDrawing = { context, ink in
            context.americasSmooth(
                ink.slope,
                [(34, 132), (52, 119), (80, 115), (112, 117), (150, 115.4), (190, 117), (222, 114), (222, 132)])
            context.americasBend(
                ink.pale, 2.2, [(50, 120), (80, 115.4), (112, 117.4), (150, 115.8), (190, 117.4), (222, 114.4)])
            context.americasBend(ink.pale, 1.3, [(56, 124), (84, 120.4), (110, 121.6), (136, 120)])
            context.americasLand(ink.haze, [(30, 132), (64, 127), (104, 124.6), (146, 123), (222, 117)])
            context.americasLand(ink.americasSand, [(40, 132), (76, 129), (112, 126.6), (150, 125), (222, 119.4)])
            context.americasLand(ink.americasSandShade, [(170, 132), (188, 126.4), (222, 123.4)])
            rancho(&context, ink)
            context.americasPalm(ink, CGPoint(x: 193, y: 126), height: 92, lean: 5)
            context.americasPalm(ink, CGPoint(x: 206, y: 126), height: 62, lean: 9)
            context.americasStones(ink, [(96, 129, 8), (104, 129.4, 6), (152, 129.6, 9), (162, 129.4, 6)])
            context.ground(ink)
        }

        private static func rancho(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for left in [200.0, 209.0, 218.0] { context.americasBox(ink.americasWood, left, 106, 1.6, 19) }
            context.americasBox(ink.americasWood, 199, 116, 24, 1.6)
            for (left, color) in [(203.0, ink.accent), (212.6, ink.leaf)] {
                context.americasPill(color, left, 108, 4, 17)
                context.americasBox(ink.pale, left + 1.6, 110, 0.9, 13)
            }
            let thatch = ink.americasWood.mix(with: ink.pale, by: 0.3)
            context.americasShape(thatch, [(193, 108), (206, 94), (222, 90), (222, 108)])
            for (left, top) in [(202.0, 102.0), (208.0, 96.0), (212.0, 103.0), (217.0, 96.0), (219.0, 103.0)] {
                context.americasLine(ink.americasWood, 0.9, [(left, top), (left - 1, top + 3.2)])
            }
        }

        static let pelicans: NativeCountryTravel = { context, ink, travel in
            for (index, seat) in [(0.0, 0.0), (-28.0, 19.0)].enumerated() {
                let place = CGPoint(x: 95 - 52 * (1 - travel) * (1 - travel) + seat.0, y: 74 - 14 * travel + seat.1)
                fly(
                    context.americasPlaced(place, scale: index == 0 ? 0.98 : 0.84, turn: -4), ink,
                    flap: 0.35 + 0.6 * sin((travel * 5 - 0.5) * .pi - Double(index) * 0.6))
            }
        }

        private static func fly(_ bird: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            let brown = ink.americasWood, pouch = ink.accent.mix(with: ink.pale, by: 0.2)
            bird.americasShape(
                ink.ridge,
                [
                    (3, -2), (-6, -2), (-9, -5 - 5 * flap), (-6, -13 - 9 * flap), (-2, -13 - 8 * flap),
                    (3, -7 - 5 * flap),
                ])
            bird.americasShape(ink.ridge, [(-9, -1), (-15, -1.4), (-14, 2.6), (-8, 2.4)])
            bird.americasBlob(brown, [(-11, 0), (-6, -3.6), (3, -3.6), (8, -1), (5, 3.6), (-3, 4.4), (-9, 3)])
            bird.americasBlob(
                ink.pale, [(5, 2), (4, -3), (6, -8), (10.4, -10.4), (13.6, -8.4), (11, -5.6), (9.4, -2), (8, 2)])
            bird.americasBlob(ink.americasSand, [(8.6, -10), (11, -11.4), (14, -9.8), (13, -8.4), (10, -8.6)])
            bird.americasShape(pouch, [(12, -8.8), (27, -4.4), (28, -2.6), (24, -1.6), (18, -2), (12.4, -5)])
            bird.americasLine(ink.ridge, 1.1, [(12.6, -9), (27, -4.6), (28.2, -2.6)])
            bird.disc(CGPoint(x: 11.8, y: -9), 0.8, ink.deep)
            bird.americasShape(
                brown,
                [
                    (5, -1.4), (-7, 0.6), (-11, -6 * flap - 0.6), (-13, -17 * flap - 1), (-8, -17.6 * flap - 1),
                    (-1, -9 * flap - 2),
                ])
            bird.americasShape(
                ink.deep,
                [
                    (-11, -6 * flap - 0.6), (-13, -17 * flap - 1), (-15, -20 * flap - 1), (-9.6, -20.4 * flap - 1.6),
                    (-8, -17.6 * flap - 1), (-8.6, -9 * flap),
                ])
            bird.americasLine(ink.americasSand, 1, [(2, -2), (-3, -7 * flap - 1), (-7.6, -14 * flap - 1)])
        }
    }
#endif
