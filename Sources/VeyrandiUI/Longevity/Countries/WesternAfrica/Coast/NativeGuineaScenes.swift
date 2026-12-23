#if os(iOS)
    import SwiftUI

    enum NativeGuineaScene {
        static let plateau: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(
                ink.slope,
                [
                    (80, 104), (92, 74), (97, 56), (104, 46), (116, 42), (136, 38), (160, 30), (190, 26), (220, 22),
                    (220, 112), (80, 112),
                ])
            context.westAfricaShape(
                ink.stone, [(97, 56), (104, 46), (116, 42), (122, 41), (118, 60), (112, 74), (96, 82), (91, 78)])
            for (left, width, foot, color) in [
                (121.0, 6.0, 78.0, ink.stone), (130, 8, 90, ink.mid), (141, 5, 84, ink.stone), (147, 4, 92, ink.mid),
                (176, 6, 88, ink.stone),
                (184, 9, 92, ink.mid), (196, 5, 80, ink.stone), (203, 8, 90, ink.mid), (214, 6, 86, ink.stone),
            ] {
                let top = 44 - (left - 128) * 0.17, right = left + width, waist = top + (foot - top) * 0.45
                context.westAfricaShape(
                    color,
                    [
                        (left, top), (right, top - 1), (right + 1, waist - 2), (right - 1, waist + 1),
                        (right, foot - 3), (left + width * 0.5, foot),
                        (left - 1, foot - 4), (left + 0.8, waist + 3), (left - 1, waist),
                    ])
            }
            context.westAfricaLine(ink.ridge, 1.6, [(119, 61), (134, 60), (149, 56)])
            context.westAfricaLine(ink.ridge, 1.6, [(177, 52), (196, 50), (222, 44)])
            context.westAfricaShape(ink.ridge, [(153, 34), (171, 30), (174, 96), (150, 96)])
            context.westAfricaShape(ink.pale, [(158, 31), (166, 29.4), (168, 62), (171, 96), (153, 96), (156, 62)])
            context.westAfricaShape(ink.stone, [(160, 38), (161.4, 37.6), (161.4, 94), (158, 94)])
            context.westAfricaShape(ink.stone, [(164, 44), (165.2, 43.6), (167.6, 94), (165.4, 94)])
            context.westAfricaFoliage(
                ink,
                [
                    (108, 44, 5), (118, 40, 6), (129, 38, 6), (141, 35, 6), (152, 31, 5), (174, 27, 6), (186, 24, 7),
                    (199, 23, 7), (213, 20, 7), (148, 64, 4), (176, 58, 4),
                ])
            context.westAfricaCurve(
                ink.haze, [(146, 100), (149, 92), (156, 94), (162, 89), (169, 94), (176, 91), (179, 100)])
        }

        static let valley: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(32, 134), (56, 118), (78, 106), (104, 99), (140, 97), (180, 96), (226, 92), (226, 134)])
            context.westAfricaFoliage(
                ink, [(84, 102, 6), (94, 98, 7), (106, 96, 6), (180, 94, 6), (192, 91, 7), (205, 90, 7), (218, 88, 8)])
            context.westAfricaCurve(
                ink.mid,
                [
                    (150, 98), (174, 98), (166, 106), (146, 112), (122, 122), (96, 134), (72, 134), (104, 120),
                    (134, 108), (146, 103),
                ])
            context.westAfricaBoxes(
                ink.pale,
                [
                    .westAfrica(152, 100, 14, 1), .westAfrica(146, 104, 6, 1), .westAfrica(138, 109, 9, 1),
                    .westAfrica(118, 114, 6, 1), .westAfrica(124, 117, 8, 1), .westAfrica(104, 122, 6, 1),
                    .westAfrica(96, 125.4, 9, 1),
                ])
            let clay = (ink.westAfricaClay, ink.roof)
            context.westAfricaHut(ink, .westAfrica(186, 72, 34, 38), wall: clay)
            context.westAfricaHut(ink, .westAfrica(136, 74, 34, 41), wall: clay)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.leaf, [(120, 135), (140, 121), (170, 117), (226, 113), (226, 135)])
            context.westAfricaHut(
                ink, .westAfrica(160, 72, 46, 54), wall: (ink.westAfricaSand, ink.westAfricaSandShade))
            context.westAfricaBoxes(ink.roof, [.westAfrica(166, 121, 23, 4), .westAfrica(189, 121, 11, 4)])
            context.westAfricaBanana(213, base: 128, height: 40, ink)
            for index in 0..<14 {
                let left = 134 + Double(index) * 6.3
                context.westAfricaShape(
                    index.isMultiple(of: 3) ? ink.westAfricaThatch : ink.westAfricaThatchShade,
                    [
                        (left, 130), (left + 0.3, 119.4 - Double(index * 5 % 3)),
                        (left + 1.4, 117.6 - Double(index * 5 % 3)), (left + 2.2, 130),
                    ])
            }
            context.westAfricaBoxes(
                ink.westAfricaThatch, [.westAfrica(133, 121.4, 86, 1.1), .westAfrica(133, 125.4, 86, 1.1)])
            context.westAfricaShape(ink.westAfricaSandShade, [(16, 131), (34, 127.4), (128, 126.4), (134, 131)])
            context.ground(ink)
        }

        static let taxi: NativeCountryTravel = { context, ink, travel in
            let car = context.westAfricaLocal(5 + 58 * travel, 129 + abs(sin(travel * 9 * .pi)) * -0.5)
            load(car, ink)
            car.westAfricaBoxes(
                ink.ground,
                [
                    .westAfrica(5.6, -22.6, 28, 1.1), .westAfrica(8, -22, 1, 2.6), .westAfrica(20, -22, 1, 2.6),
                    .westAfrica(31, -22, 1, 2.6),
                ])
            car.westAfricaShape(ink.pale, [(2, -12), (4.4, -19.6), (6, -20.4), (32, -20.4), (34, -19.6), (40, -12)])
            car.westAfricaShape(ink.deep, [(4.6, -12), (6.4, -18.4), (12.6, -18.4), (12.6, -12)])
            car.westAfricaShape(ink.deep, [(14.2, -12), (14.2, -18.4), (23, -18.4), (23, -12)])
            car.westAfricaShape(ink.deep, [(24.6, -12), (24.6, -18.4), (32.4, -18.4), (37, -12)])
            car.westAfricaShape(ink.slope, [(27, -12), (30, -18.4), (32, -18.4), (29.6, -12)])
            car.westAfricaShape(
                ink.accent, [(0.6, -4), (0.6, -11), (2, -12.4), (40, -12.4), (50, -10.6), (51.6, -8.4), (51.6, -4)])
            car.westAfricaShape(ink.westAfricaThatchShade, [(0.6, -3.6), (0.6, -6.2), (51.6, -6.2), (51.6, -3.6)])
            car.westAfricaBoxes(
                ink.westAfricaThatchShade,
                [.westAfrica(13, -12, 0.8, 7), .westAfrica(23.6, -12, 0.8, 7), .westAfrica(38, -12, 0.8, 6)])
            car.westAfricaBoxes(
                ink.pale,
                [.westAfrica(49.4, -9.6, 2.2, 2.6), .westAfrica(15, -10, 2.6, 0.9), .westAfrica(26, -10, 2.6, 0.9)])
            car.westAfricaBoxes(ink.roof, [.westAfrica(0.4, -10.6, 1.6, 3.4)])
            car.westAfricaBoxes(ink.slope, [.westAfrica(-0.6, -5, 4, 1.6), .westAfrica(49, -5, 4, 1.6)])
            for wheel in [10.4, 42.4] {
                car.westAfricaDots(ink.ground, [(wheel, -4.4, 4.8)])
                car.westAfricaDots(ink.stone, [(wheel, -4.4, 2.5)])
                let turn = travel * 13
                car.westAfricaLine(
                    ink.ground, 0.8,
                    [
                        (wheel - cos(turn) * 2.2, -4.4 - sin(turn) * 2.2), (wheel, -4.4),
                        (wheel + cos(turn) * 2.2, -4.4 + sin(turn) * 2.2),
                    ])
            }
        }

        private static func load(_ car: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, top, width, color) in [
                (7.0, -29.0, 11.0, ink.westAfricaClay), (18.6, -28, 12, ink.leaf), (10, -35, 13, ink.stone),
                (24, -32.4, 7, ink.roof),
            ] {
                car.westAfricaShape(
                    color,
                    [
                        (left, top + 7), (left, top + 1), (left + 1, top), (left + width - 1, top),
                        (left + width, top + 1), (left + width, top + 7),
                    ])
                car.westAfricaBox(ink.westAfricaThatchShade, left + width * 0.4, top, 1, 7)
            }
        }
    }
#endif
