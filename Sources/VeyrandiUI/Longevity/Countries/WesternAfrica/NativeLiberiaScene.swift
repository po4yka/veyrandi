#if os(iOS)
    import SwiftUI

    enum NativeLiberiaScene {
        static let cape: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope, [(120, 110), (134, 84), (150, 66), (168, 56), (190, 46), (208, 40), (226, 42), (226, 110)])
            context.westAfricaCurve(
                ink.mid, [(44, 134), (60, 118), (80, 108), (110, 104), (150, 102), (226, 100), (226, 134)])
            context.westAfricaBoxes(
                ink.slope, [.westAfrica(86, 111, 16, 1), .westAfrica(70, 116, 14, 1), .westAfrica(104, 107.4, 12, 1)])
            context.westAfricaCurve(
                ink.westAfricaSand, [(40, 135), (64, 122), (90, 115), (116, 110), (150, 105), (226, 102), (226, 134)])
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(66, 135), (92, 120), (118, 112), (150, 107), (190, 103), (226, 100), (226, 134)])
            context.westAfricaPalm(102, base: 118, height: 74, lean: -9, ink)
            context.westAfricaPalm(113, base: 114, height: 50, lean: -3, ink)
            context.westAfricaPalm(212, base: 106, height: 80, lean: 3, ink)
            context.westAfricaFoliage(ink, [(122, 108, 5), (196, 98, 8), (212, 96, 9)])
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.roof, 176, 36, 7, 18)
            context.westAfricaBox(ink.westAfricaClayShade, 180.4, 36, 2.6, 18)
            context.westAfricaBox(ink.westAfricaClay, 175, 34.4, 9, 2.4)
            context.westAfricaBox(ink.stone, 134, 60, 66, 54)
            for (top, high) in [(65.0, 14.0), (89.0, 17.0)] {
                for bay in 0..<4 {
                    let left = 139 + Double(bay) * 15.4, door = bay == 1 && top > 80
                    context.westAfricaBox(ink.pale, left - 2.6, top - 1.4, 11.2, high + 1.4)
                    context.westAfricaBoxes(
                        ink.leaf, [.westAfrica(left - 2, top, 2, high), .westAfrica(left + 6, top, 2, high)])
                    context.westAfricaBox(door ? ink.westAfricaThatchShade : ink.deep, left, top, 6, door ? 22 : high)
                    if !door {
                        context.westAfricaBoxes(
                            ink.slope,
                            [.westAfrica(left, top + high / 2, 6, 0.8), .westAfrica(left + 2.6, top, 0.8, high)])
                    }
                }
            }
            for index in 0..<6 {
                context.westAfricaBox(ink.westAfricaClayShade, 127.4 + Double(index) * 14.6, 111, 5, 12)
                context.westAfricaBox(ink.roof, 127.4 + Double(index) * 14.6, 111, 3, 12)
            }
            for (deck, top) in [(84.0, 60.0), (109, 86)] {
                context.westAfricaBoxes(
                    ink.pale, (0..<6).map { .westAfrica(128.8 + Double($0) * 14.6, top, 2, deck - top) })
                context.westAfricaBoxes(
                    ink.haze, (0..<32).map { .westAfrica(129.6 + Double($0) * 2.4, deck - 6.6, 0.8, 6.6) })
                context.westAfricaBoxes(
                    ink.pale, [.westAfrica(127, deck - 7.6, 78, 1.3), .westAfrica(126, deck, 80, 2.4)])
                context.westAfricaBox(ink.slope, 126, deck + 2, 80, 0.9)
            }
            for step in 0..<5 {
                context.westAfricaBox(
                    step.isMultiple(of: 2) ? ink.pale : ink.stone, 151 - Double(step), 111 + Double(step) * 2.6,
                    13 + Double(step) * 2, 2.6)
            }
            houseRoof(context, ink)
        }

        private static func houseRoof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaShape(ink.westAfricaClayShade, [(121, 61), (138, 44), (196, 44), (211, 61)])
            context.westAfricaShape(ink.roof, [(121, 61), (138, 44), (184, 44), (193, 61)])
            context.westAfricaBoxes(ink.westAfricaClay, [.westAfrica(138, 43.4, 58, 1.6)])
            for rib in 0..<7 {
                let left = 141 + Double(rib) * 6.6
                context.westAfricaLine(ink.westAfricaClay, 0.8, [(left, 45), (left - 5 + Double(rib) * 1.5, 60)])
            }
            context.westAfricaShape(ink.pale, [(152, 57), (152, 49), (159, 42), (166, 49), (166, 57)])
            context.westAfricaBox(ink.deep, 156.4, 48.6, 5.2, 7)
            context.westAfricaShape(
                ink.westAfricaClayShade, [(149.6, 50.4), (159, 40), (168.4, 50.4), (166, 50.4), (159, 43), (152, 50.4)])
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(26, 135), (54, 127), (88, 123), (130, 124), (180, 122.4), (226, 120), (226, 136)])
            context.westAfricaCurve(ink.leaf, [(150, 135), (176, 126.4), (226, 124), (226, 136)])
            context.westAfricaFoliage(
                ink, [(178, 121, 5), (188, 119, 6.4), (199, 121, 5), (133, 122, 4.6), (140, 123, 4)])
            context.westAfricaDots(
                ink.accent, [(176, 119, 1), (185, 116, 1), (191, 119, 1), (199, 118.6, 1), (133, 120, 1)])
            context.westAfricaBanana(214, base: 128, height: 36, ink)
            context.westAfricaGrass(ink.westAfricaForest, [(118, 129.6, 7), (160, 130, 6), (196, 130, 7)])
            context.ground(ink)
        }

        static let hippo: NativeCountryTravel = { context, ink, travel in
            let hippo = context.westAfricaLocal(8 + 38 * travel, 129, scale: 1.04)
            let hide = ink.ridge, dark = ink.deep, belly = ink.stone.mix(with: ink.roof, by: 0.2)
            hippo.westAfricaLine(dark, 1.6, [(3, -16.6), (0.8, -14), (1, -11)])
            hippo.westAfricaWalk(dark, hoof: ink.ground, [(11, -8.4, 2.4), (28, -8.4, -0.9)], width: 4.2, travel)
            hippo.westAfricaCurve(
                hide,
                [
                    (2, -13), (3.4, -19), (9, -22.4), (17, -23), (25, -22), (31, -22.4), (36, -23), (40, -21.4),
                    (43.6, -17.8), (47.4, -17.4), (50.4, -14.6), (50.6, -9.6), (47.6, -6.2), (41, -6), (35, -7.4),
                    (30, -6.4), (20, -5), (10, -5.4), (4, -7.6),
                ])
            hippo.westAfricaCurve(
                belly, [(8, -7), (18, -8.4), (28, -8.6), (33, -9.8), (28, -5.6), (18, -4.6), (11, -5)])
            hippo.westAfricaCurve(ink.slope, [(7, -19.6), (14, -21.6), (22, -21.4), (17, -19.4), (10, -18)])
            hippo.westAfricaCurve(
                belly,
                [(41, -11.6), (46, -13.4), (50.6, -12), (50.4, -8.8), (47.4, -6.2), (41, -6), (36, -7.4), (37.6, -10)])
            hippo.westAfricaLine(dark, 0.9, [(38, -9), (42, -8.4), (46.4, -9), (50.4, -10.4)])
            hippo.westAfricaOval(dark, 46.6, -16.8, 2, 1.3)
            hippo.westAfricaWalk(hide, hoof: ink.stone, [(7.4, -10, -0.8), (31.6, -10, 0.8)], width: 4.8, travel)
            hippo.westAfricaCurve(dark, [(31.4, -21.6), (31, -24.4), (33, -25.6), (34.8, -23.8), (34.2, -21.6)])
            hippo.westAfricaOval(ink.westAfricaClay, 32.2, -24.4, 1.4, 1.7)
            hippo.westAfricaDots(ink.pale, [(38.6, -19.4, 1.2)])
            hippo.westAfricaDots(ink.ground, [(38.8, -19.4, 0.8)])
        }
    }
#endif
