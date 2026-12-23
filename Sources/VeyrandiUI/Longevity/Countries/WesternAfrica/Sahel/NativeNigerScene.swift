#if os(iOS)
    import SwiftUI

    enum NativeNigerScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 116, y: 46), radius: 15, ink)
            context.westAfricaShape(
                ink.slope,
                [
                    (84, 114), (98, 98), (108, 90), (116, 94), (126, 82), (136, 78), (146, 84), (158, 74), (180, 70),
                    (198, 64), (210, 68), (220, 62), (220, 114),
                ])
            context.westAfricaShape(
                ink.stone, [(108, 90), (116, 94), (126, 82), (136, 78), (130, 92), (120, 104), (100, 108), (102, 98)])
            context.westAfricaCurve(
                ink.westAfricaSand,
                [(34, 134), (54, 119), (76, 110), (102, 105), (140, 106), (180, 102), (226, 100), (226, 134)])
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(76, 110), (102, 105), (116, 107), (106, 113), (116, 122), (90, 126), (74, 124), (86, 116)])
            for (left, top, width, base) in [(118.0, 95.0, 16.0, 114.0), (192, 82, 28, 114)] {
                context.westAfricaBox(ink.westAfricaClay, left, top, width, base - top)
                context.westAfricaBox(ink.roof, left + width * 0.66, top, width * 0.34, base - top)
                for edge in [left - 0.4, left + width - 3] {
                    context.westAfricaShape(
                        ink.westAfricaClay, [(edge, top + 0.4), (edge + 1.7, top - 5), (edge + 3.4, top + 0.4)])
                }
                context.westAfricaBoxes(
                    ink.deep, [.westAfrica(left + 4, top + 5, 2.4, 3.4), .westAfrica(left + 9, top + 5, 2.4, 3.4)])
            }
        }

        static let mosque: NativeCountryDrawing = { context, ink in
            func half(_ top: Double) -> Double { 5.4 + (top - 14) * 0.108 }
            context.westAfricaShape(
                ink.roof,
                [
                    (163 - half(14), 15.4), (163, 13.4), (163 + half(14), 15.4), (163 + half(118), 118),
                    (163 - half(118), 118),
                ])
            context.westAfricaShape(
                ink.westAfricaClayShade, [(166, 14.4), (163 + half(14), 15.4), (163 + half(118), 118), (169, 118)])
            context.westAfricaShape(ink.westAfricaClay, [(159.6, 16), (161, 16), (156, 118), (151, 118)])
            for left in [156.8, 161.2, 165.8] {
                context.westAfricaShape(
                    left > 165 ? ink.westAfricaClayShade : ink.roof,
                    [(left, 15.8), (left + 1.6, 10.4), (left + 3.2, 15.8)])
            }
            for row in 0..<8 {
                let top = 23 + Double(row) * 9.6, reach = half(top)
                context.westAfricaBoxes(
                    ink.westAfricaThatchShade,
                    [
                        .westAfrica(163 - reach - 3.4, top, 6.4, 1.5),
                        .westAfrica(163 - reach * 0.34, top + 0.4, 3.4, 1.6),
                        .westAfrica(163 + reach * 0.34, top + 0.4, 3, 1.6), .westAfrica(163 + reach - 2.6, top, 6, 1.5),
                    ])
            }
            context.westAfricaBoxes(
                ink.ground,
                [.westAfrica(161.4, 27.4, 2, 3.6), .westAfrica(161.2, 47, 2.2, 4), .westAfrica(161, 66.4, 2.4, 4.4)])
            hall(context, ink)
        }

        private static func hall(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaShape(ink.westAfricaClay, [(136, 121), (137, 96), (200, 96), (201, 121)])
            context.westAfricaShape(ink.roof, [(186, 121), (186, 96), (200, 96), (201, 121)])
            for index in 0..<8 {
                let left = 136 + Double(index) * 8.7
                context.westAfricaShape(
                    index < 6 ? ink.westAfricaClay : ink.roof,
                    [(left, 97), (left + 0.6, 92.6), (left + 1.9, 90), (left + 3.2, 92.6), (left + 3.8, 97)])
            }
            context.westAfricaBoxes(
                ink.westAfricaThatchShade, (0..<6).map { .westAfrica(141.6 + Double($0) * 9.6, 99.4, 2.6, 1.4) })
            context.westAfricaLancets(ink.pale, [.westAfrica(154.6, 101, 16.8, 20)])
            context.westAfricaLancets(ink.westAfricaClayShade, [.westAfrica(157, 104.4, 12, 16.6)])
            context.westAfricaBox(ink.westAfricaThatchShade, 159, 109, 8, 12)
            context.westAfricaBoxes(
                ink.accent,
                [
                    .westAfrica(160.4, 111, 2, 2), .westAfrica(163.8, 111, 2, 2), .westAfrica(160.4, 115, 2, 2),
                    .westAfrica(163.8, 115, 2, 2),
                ])
            for left in [143.0, 177, 190] {
                context.westAfricaBox(ink.pale, left, 105, 6.4, 8)
                context.westAfricaBox(ink.deep, left + 1.4, 106.4, 3.6, 5.4)
            }
        }

        static let square: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(24, 135), (52, 127), (90, 122.4), (140, 121), (190, 122), (226, 119), (226, 136)])
            context.westAfricaCurve(
                ink.westAfricaSand, [(90, 135), (130, 126.6), (180, 127), (226, 124.4), (226, 136)])
            context.westAfricaPalm(209, base: 126, height: 50, lean: 3, ink)
            context.westAfricaPalm(203, base: 127, height: 32, lean: -4, ink)
            context.westAfricaGrass(ink.leaf, [(140, 129.6, 5), (196, 130, 7), (214, 130, 7)])
            context.ground(ink)
        }

        static let caravan: NativeCountryTravel = { context, ink, travel in
            camel(context.westAfricaLocal(4 + 30 * travel, 129, scale: 0.56), ink, travel + 0.04, loaded: false)
            camel(context.westAfricaLocal(36 + 30 * travel, 129, scale: 0.92), ink, travel, loaded: true)
        }

        private static func camel(_ animal: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double, loaded: Bool) {
            let coat = ink.westAfricaThatch, dark = ink.westAfricaThatchShade
            animal.westAfricaLine(dark, 1.1, [(4, -25), (1.6, -20), (2, -14)])
            animal.westAfricaWalk(dark, hoof: ink.deep, [(11.6, -19, 2.4), (33, -18.6, -0.9)], width: 2.8, travel)
            animal.westAfricaCurve(
                coat,
                [
                    (3, -22), (5, -27), (10, -29.6), (14, -34.6), (18, -37), (22, -34.6), (26, -29.6), (31, -27.6),
                    (36, -25.4), (41, -27),
                    (45, -33), (46.4, -39), (50, -42), (55, -41), (59, -38), (58, -35.6), (52.6, -36), (50, -34),
                    (48, -27), (43, -20),
                    (37, -17), (28, -16.4), (18, -18), (9, -19), (5, -19),
                ])
            animal.westAfricaCurve(dark, [(31, -18), (36, -20), (43, -21), (38, -16.6), (33, -15.4)])
            animal.westAfricaCurve(
                ink.westAfricaSandShade, [(8, -26), (13, -31), (17, -34.6), (19, -33), (15, -28), (10, -24.4)])
            animal.westAfricaWalk(coat, hoof: ink.deep, [(7.6, -21, -0.8), (35, -20, 0.8)], width: 3.2, travel)
            animal.westAfricaCurve(coat, [(48.6, -41), (47.4, -45), (49, -45.4), (50.6, -41.6)])
            animal.westAfricaDots(ink.ground, [(53.4, -39.4, 0.9), (58, -37.6, 0.5)])
            animal.westAfricaLine(ink.roof, 0.9, [(52, -36), (55.4, -38.6), (54, -41)])
            guard loaded else { return }
            animal.westAfricaCurve(
                ink.roof, [(9, -30), (14, -36), (18, -39), (23, -36), (28, -29.6), (28, -20), (19, -19), (10, -20.4)])
            animal.westAfricaBoxes(ink.accent, [.westAfrica(10, -27.4, 17.6, 1.5), .westAfrica(10, -22.4, 17.6, 1.5)])
            for index in 0..<4 {
                animal.westAfricaShape(
                    ink.pale,
                    [
                        (11 + Double(index) * 4.2, -23.4), (13 + Double(index) * 4.2, -26),
                        (15 + Double(index) * 4.2, -23.4),
                    ])
            }
            animal.westAfricaTeeth(ink.westAfricaClayShade, .westAfrica(10, -20.6, 18, 3), count: 7, raised: false)
            animal.westAfricaCurve(
                ink.westAfricaThatchShade,
                [
                    (14, -37), (13.4, -43), (15.6, -43.4), (18, -39.6), (22, -39.4), (23.6, -44.4), (25.4, -43.4),
                    (24, -36),
                ])
        }
    }
#endif
