#if os(iOS)
    import SwiftUI

    enum NativeCongoKinshasaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.haze,
                [
                    (158, 40), (150, 30), (140, 26), (132, 18), (138, 10), (150, 11), (158, 6), (172, 7), (180, 13),
                    (176, 21),
                    (168, 25), (172, 34), (176, 42),
                ])
            context.westAfricaCurve(
                ink.stone,
                [
                    (166, 42), (164, 32), (156, 24), (160, 16), (172, 14), (180, 13), (176, 21), (168, 25), (172, 34),
                    (176, 42),
                ])
            context.westAfricaShape(ink.roof, [(143, 42), (150, 37), (178, 36), (186, 42), (178, 50), (150, 50)])
            context.westAfricaShape(ink.accent, [(150, 44), (156, 40), (174, 40), (180, 44), (174, 52), (154, 52)])
            context.westAfricaShape(
                ink.mid,
                [
                    (58, 128), (78, 110), (98, 90), (116, 70), (130, 52), (140, 41), (145, 41), (150, 45.4), (158, 44),
                    (166, 46.4), (176, 44), (183, 40), (188, 41), (198, 53), (212, 70), (224, 82), (224, 128),
                ])
            context.westAfricaShape(
                ink.ridge,
                [
                    (166, 46.4), (176, 44), (183, 40), (188, 41), (198, 53), (212, 70), (224, 82), (224, 128),
                    (178, 128), (170, 96),
                    (173, 70),
                ])
            for gully in [
                [(142.0, 44.0), (134, 58), (124, 74), (120, 88), (128, 74), (138, 58), (144, 46)],
                [(152, 48), (148, 64), (140, 84), (138, 98), (146, 84), (152, 66), (155, 49)],
                [(160, 50), (160, 68), (156, 90), (162, 90), (164, 70), (163, 50)],
            ] { context.westAfricaCurve(ink.ridge, gully) }
            for gully in [
                [(178.0, 47.0), (182, 62), (192, 82), (200, 94), (194, 78), (186, 60), (181, 46)],
                [(188, 46), (198, 60), (210, 78), (218, 86), (208, 70), (198, 56), (191, 46)],
            ] { context.westAfricaCurve(ink.deep, gully) }
        }

        static let forest: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaForest,
                [(44, 134), (62, 118), (80, 108), (104, 101), (132, 96), (164, 97), (196, 92), (228, 88), (228, 136)])
            context.westAfricaFoliage(
                ink,
                [
                    (70, 115, 5), (80, 109, 6), (92, 105, 6), (104, 101, 7), (118, 98, 7), (131, 95, 7), (145, 95, 7),
                    (159, 95, 7), (174, 93, 8), (189, 91, 7), (203, 89, 8), (218, 87, 8),
                ])
            for (center, base, height) in [(196.0, 92.0, 30.0), (120, 100, 26)] {
                context.westAfricaShape(
                    ink.westAfricaThatch,
                    [
                        (center - 1.4, base), (center - 0.8, base - height), (center + 0.8, base - height),
                        (center + 1.4, base),
                    ])
                context.westAfricaFoliage(
                    ink,
                    [
                        (center - 7, base - height, 5), (center + 7, base - height + 1, 5),
                        (center, base - height - 5, 6.4),
                    ])
            }
        }

        static let bananas: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(30, 135), (58, 125), (96, 119), (140, 120), (184, 117), (226, 116), (226, 136)])
            context.westAfricaCurve(ink.leaf, [(110, 135), (140, 126.4), (176, 125), (226, 123), (226, 136)])
            context.westAfricaBanana(154, base: 128, height: 40, ink)
            context.westAfricaBanana(186, base: 129, height: 52, ink)
            context.westAfricaBanana(212, base: 129, height: 42, ink)
            for (left, base) in [(188.0, 104.0), (156, 110)] {
                context.westAfricaCurve(
                    ink.accent,
                    [
                        (left, base), (left + 4, base - 1), (left + 5, base + 6), (left + 2, base + 9),
                        (left - 0.6, base + 5),
                    ])
                context.westAfricaDots(ink.westAfricaClayShade, [(left + 2.4, base + 11, 1.6)])
            }
            context.westAfricaGrass(ink.westAfricaForest, [(136, 129.6, 7), (170, 130, 6), (200, 130, 7)])
            context.ground(ink)
        }

        static let okapi: NativeCountryTravel = { context, ink, travel in
            let okapi = context.westAfricaLocal(9 + 44 * travel, 129, scale: 1.04)
            let coat = ink.westAfricaHide, white = ink.pale
            okapi.westAfricaLine(coat, 1.2, [(4, -21), (1.8, -17), (2, -11)])
            okapi.westAfricaDots(ink.ground, [(1.9, -10.4, 1.2)])
            okapi.westAfricaWalk(ink.stone, hoof: ink.ground, [(11, -13, 2.4), (30, -14, -0.9)], width: 2.4, travel)
            okapi.westAfricaCurve(
                coat,
                [
                    (3.4, -20), (6, -24.4), (13, -26.4), (21, -28.4), (27, -32), (31.6, -39), (35, -43), (39, -41),
                    (38.6, -35),
                    (36.6, -27), (34, -19), (29, -15.4), (20, -13.6), (12, -13.4), (6, -13.6),
                ])
            okapi.westAfricaWalk(white, hoof: ink.ground, [(8, -14, -0.8), (30.6, -15, 0.8)], width: 2.9, travel)
            okapi.westAfricaCurve(coat, [(3.6, -20), (8, -21), (12.6, -17), (10.6, -10.6), (6, -10.6)])
            okapi.westAfricaCurve(coat, [(27.4, -19), (34, -20), (33.4, -10.8), (28.6, -10.8)])
            for stripe in 0..<5 {
                let top = -20.6 + Double(stripe) * 2.3
                okapi.westAfricaLine(
                    white, 0.95,
                    [(3.8 + Double(stripe) * 0.5, top + 0.6), (7, top - 0.5), (11.4 - Double(stripe) * 0.3, top + 0.8)])
            }
            for stripe in 0..<3 {
                let top = -16.6 + Double(stripe) * 2.3
                okapi.westAfricaLine(white, 0.95, [(28.4, top + 0.4), (31, top - 0.2), (33.2, top + 0.4)])
            }
            okapi.westAfricaCurve(coat, [(34, -41), (29.4, -45.4), (27.6, -49), (32, -48), (36, -43)])
            okapi.westAfricaCurve(coat, [(37, -42), (37.6, -48), (40.4, -51), (41, -46), (39.4, -41.6)])
            okapi.westAfricaCurve(ink.westAfricaClay, [(38, -43), (38.6, -47), (40, -48.8), (40, -45), (39.2, -42.6)])
            okapi.westAfricaCurve(
                ink.stone, [(34, -42.6), (39.4, -43.4), (43, -40), (43.4, -36), (39, -34), (34.6, -36.6)])
            okapi.westAfricaCurve(
                ink.ground, [(41, -41.4), (45, -38), (49, -33.6), (47.6, -31.4), (43, -33), (40.6, -36.6)])
            okapi.westAfricaShape(ink.westAfricaThatch, [(39.4, -43), (39.2, -46.4), (40.6, -46.4), (41.4, -42)])
            okapi.westAfricaDots(ink.ground, [(40, -39.6, 0.9)])
            okapi.westAfricaDots(ink.pale, [(47.4, -33.2, 0.5)])
        }
    }

    enum NativeCongoBrazzavilleScene {
        static let park: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(36, 134), (58, 118), (86, 110), (130, 106), (226, 100), (226, 134)])
            context.westAfricaPalm(94, base: 116, height: 62, lean: -5, ink)
            context.westAfricaFoliage(
                ink, [(70, 111, 6), (81, 106, 7), (92, 104, 6), (200, 48, 9), (214, 42, 9), (188, 54, 7), (222, 54, 9)])
        }

        static let basilica: NativeCountryDrawing = { context, ink in
            nave(context, ink)
            let shade = ink.roof.mix(with: ink.deep, by: 0.35)
            context.westAfricaShape(ink.leaf, [(121, 45), (128.6, 6), (129.4, 6), (137, 45)])
            context.westAfricaShape(ink.westAfricaForest, [(130.4, 45), (129.2, 6), (129.4, 6), (137, 45)])
            context.westAfricaLine(ink.accent, 0.9, [(129, 9), (129, 1.6)])
            context.westAfricaLine(ink.accent, 0.9, [(127, 4), (131, 4)])
            for rib in 0..<4 {
                let top = 17 + Double(rib) * 7, half = 2.4 + Double(rib) * 1.35
                context.westAfricaLine(ink.westAfricaMeadow, 0.8, [(129 - half + 0.6, top), (130, top)])
            }
            context.westAfricaShape(ink.westAfricaSand, [(119, 68), (120.4, 44), (137.6, 44), (139, 68)])
            context.westAfricaShape(ink.westAfricaSandShade, [(130.6, 68), (130.4, 44), (137.6, 44), (139, 68)])
            context.westAfricaLancets(
                ink.deep,
                [.westAfrica(122.6, 47.4, 3, 9), .westAfrica(127.4, 47.4, 3, 9), .westAfrica(132.6, 47.4, 3, 9)])
            context.westAfricaBox(ink.westAfricaClay, 118.4, 43.6, 21.2, 1.8)
            context.westAfricaShape(
                ink.westAfricaSand, [(103, 121), (106, 98), (118, 67), (129, 59), (140, 67), (152, 98), (155, 121)])
            context.westAfricaShape(
                ink.westAfricaSandShade, [(141, 121), (139, 90), (129, 59), (140, 66), (152, 98), (155, 121)])
            context.westAfricaShape(
                ink.leaf,
                [
                    (103.6, 100), (116, 66), (129, 57), (142, 66), (154.4, 100), (151, 100), (139.6, 69), (129, 61.4),
                    (118.4, 69), (107, 100),
                ])
            stonework(context, ink, shade)
        }

        private static func stonework(_ context: GraphicsContext, _ ink: NativeCountryInk, _ shade: Color) {
            var stones = Path()
            for row in 0..<7 {
                let top = 76 + Double(row) * 6.2, inset = 16.6 - Double(row) * 2.1
                stones.addRect(.westAfrica(102 + inset, top, 4, 1))
                stones.addRect(.westAfrica(104.4 + inset, top + 3, 3.4, 1))
            }
            context.fill(stones, with: .color(ink.westAfricaSandShade))
            context.westAfricaLancets(ink.westAfricaClay, [.westAfrica(114, 70, 30, 51)])
            context.westAfricaLancets(shade, [.westAfrica(116.6, 74.6, 24.8, 46.4)])
            context.westAfricaLancets(
                ink.accent,
                [.westAfrica(119.6, 80, 5, 20), .westAfrica(126.5, 77.6, 5, 22.4), .westAfrica(133.4, 80, 5, 20)])
            context.westAfricaBoxes(shade, (0..<5).map { .westAfrica(118, 84 + Double($0) * 3.6, 22, 0.9) })
            context.westAfricaBox(ink.westAfricaClay, 117, 101, 24, 2)
            context.westAfricaBoxes(
                ink.ground,
                [.westAfrica(119.6, 104, 4.6, 17), .westAfrica(126.4, 104, 5.2, 17), .westAfrica(133.8, 104, 4.6, 17)])
            context.westAfricaBoxes(ink.pale, [.westAfrica(101, 119.4, 56, 1.8), .westAfrica(98, 121.2, 62, 1.8)])
        }

        private static func nave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaBox(ink.westAfricaSandShade, 146, 92, 76, 29)
            context.westAfricaShape(ink.leaf, [(130, 56), (222, 56), (222, 98), (150, 98)])
            for row in 0..<7 {
                let top = 58.4 + Double(row) * 5.6, start = 132 + Double(row) * 2.6
                context.westAfricaTeeth(
                    row.isMultiple(of: 2) ? ink.westAfricaForest : ink.westAfricaMeadow,
                    .westAfrica(start, top, 222 - start, 2), count: 15, raised: false)
            }
            context.westAfricaBox(ink.westAfricaMeadow, 130, 55, 92, 2)
            for bay in 0..<4 {
                let center = 161 + Double(bay) * 17
                context.westAfricaShape(ink.westAfricaForest, [(center - 8.4, 100), (center, 78), (center + 8.4, 100)])
                context.westAfricaShape(
                    ink.westAfricaSand,
                    [(center - 6.4, 121), (center - 6.4, 98), (center, 82), (center + 6.4, 98), (center + 6.4, 121)])
                context.westAfricaShape(
                    ink.westAfricaSandShade,
                    [(center + 2.6, 121), (center + 2.6, 88.4), (center + 6.4, 98), (center + 6.4, 121)])
                context.westAfricaLancets(ink.westAfricaClay, [.westAfrica(center - 4.6, 91, 9.2, 24)])
                context.westAfricaLancets(ink.deep, [.westAfrica(center - 3.4, 93.4, 6.8, 21.6)])
                context.westAfricaBoxes(
                    ink.westAfricaClay, [.westAfrica(center - 0.5, 94, 1, 21), .westAfrica(center - 3.4, 104, 6.8, 1)])
            }
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade, [(30, 135), (62, 126), (100, 122), (150, 121.6), (226, 121), (226, 136)])
            context.westAfricaCurve(ink.westAfricaMeadow, [(150, 135), (172, 125), (200, 123), (226, 122), (226, 136)])
            context.westAfricaFoliage(
                ink, [(166, 123, 5), (176, 121, 6), (188, 123, 5), (218, 122, 7), (72, 124, 4), (80, 122, 5)])
            context.westAfricaDots(
                ink.accent,
                [(164, 121, 1), (174, 118.4, 1), (179, 121.4, 1), (188, 121, 1), (217, 118, 1), (79, 120, 1)])
            context.ground(ink)
        }

        static let parrots: NativeCountryTravel = { context, ink, travel in
            for (left, top, size, phase) in [(7.0, 100.0, 1.2, 0.0), (43, 105, 0.92, 1.7), (12, 122, 0.92, 3.1)] {
                let rise = 17 * travel + 1.6 * sin(travel * 5 * .pi + phase)
                parrot(
                    context.westAfricaLocal(left + 22 * travel, top - rise, scale: size), ink,
                    sin(travel * 14 * .pi + 1.1 + phase))
            }
        }

        private static func parrot(_ bird: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let tip = -15 * beat - 3
            bird.westAfricaCurve(
                ink.ridge, [(9, -4), (6, tip * 0.6), (1, tip), (5.6, tip * 0.86), (13, tip * 0.4 - 2), (15, -4)])
            bird.westAfricaShape(ink.roof, [(4, -2), (-2.6, 0), (-3.4, 2.4), (-2, 4.8), (0.6, 4.6), (5.4, 2.8)])
            bird.westAfricaLine(ink.westAfricaClayShade, 0.8, [(-2.4, 2.6), (4, 0.8)])
            bird.westAfricaCurve(
                ink.mid,
                [
                    (3, 1), (6.6, -3.6), (12, -5.6), (17, -7.6), (21.6, -7.6), (24, -4.4), (22.6, -0.6), (17, 2.6),
                    (10, 4.4), (5, 3.4),
                ])
            bird.westAfricaCurve(ink.stone, [(7, 2.6), (12, 0.4), (18, -0.6), (17, 1.8), (11, 3.4)])
            bird.westAfricaCurve(ink.pale, [(18.4, -5.6), (22, -6.2), (23.6, -3.4), (20.4, -1.4), (18, -3)])
            bird.westAfricaCurve(
                ink.ground, [(22.6, -5.8), (26, -5), (27.2, -2.2), (26, 0.8), (24.8, -1.4), (22.6, -2)])
            bird.westAfricaDots(ink.ground, [(20.6, -4.2, 0.8)])
            bird.westAfricaCurve(
                ink.slope,
                [(8, -2.4), (4, tip * 0.7), (-2, tip * 1.06), (3.4, tip * 0.9), (12, tip * 0.42), (15.6, -2)])
            bird.westAfricaCurve(
                ink.ridge,
                [(3.4, tip * 0.74), (-2, tip * 1.06), (3.4, tip * 0.94), (9.6, tip * 0.56), (6.4, tip * 0.6)])
        }
    }
#endif
