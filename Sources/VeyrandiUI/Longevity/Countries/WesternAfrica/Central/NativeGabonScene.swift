#if os(iOS)
    import SwiftUI

    enum NativeGabonScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaForest,
                [
                    (56, 134), (66, 114), (78, 98), (92, 82), (106, 72), (124, 62), (146, 52), (168, 44), (194, 38),
                    (226, 34),
                    (226, 118),
                ])
            for (center, base, height) in [(196.0, 60.0, 46.0), (128, 74, 34)] {
                context.westAfricaShape(
                    ink.westAfricaThatch,
                    [
                        (center - 1.6, base + 4), (center - 1, base - height), (center + 1, base - height),
                        (center + 1.8, base + 4),
                    ])
                context.westAfricaFoliage(
                    ink,
                    [
                        (center - 8, base - height + 1, 6), (center + 9, base - height + 2, 6),
                        (center, base - height - 5, 8),
                    ])
            }
            context.westAfricaFoliage(
                ink,
                [
                    (86, 90, 7), (98, 82, 8), (112, 74, 8), (127, 68, 7), (142, 62, 8), (158, 57, 8), (174, 52, 9),
                    (206, 47, 9), (218, 43, 8), (190, 50, 7),
                ])
            context.westAfricaPalm(108, base: 84, height: 40, lean: -4, ink)
            context.westAfricaPalm(163, base: 66, height: 40, lean: 3, ink)
        }

        static let hospital: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(48, 132), (62, 116), (76, 107), (96, 100), (130, 92), (160, 78), (190, 74), (226, 74), (226, 122)])
            context.westAfricaBoxes(
                ink.westAfricaClayShade, (0..<6).map { .westAfrica(158 + Double($0) * 10, 80, 2, 5) })
            context.westAfricaBox(ink.pale, 156, 70, 40, 11)
            context.westAfricaBox(ink.stone, 196, 70, 17, 11)
            context.westAfricaBoxes(ink.deep, (0..<6).map { .westAfrica(160 + Double($0) * 8.6, 72.6, 3.6, 5.4) })
            context.westAfricaShape(ink.roof, [(151, 70), (160, 60), (208, 60), (218, 70)])
            context.westAfricaShape(ink.westAfricaClayShade, [(196, 70), (190, 60), (208, 60), (218, 70)])
            context.westAfricaFoliage(ink, [(146, 88, 5), (154, 90, 5), (218, 88, 6)])
            context.westAfricaBoxes(
                ink.westAfricaClayShade, (0..<10).map { .westAfrica(96 + Double($0) * 13, 109, 3, 7) })
            context.westAfricaBox(ink.ridge, 92, 92, 128, 17)
            context.westAfricaBox(ink.stone, 98, 92, 122, 17)
            for bay in 0..<9 {
                let left = 101 + Double(bay) * 13.6
                context.westAfricaBox(
                    bay == 4 ? ink.westAfricaThatchShade : ink.deep, left, 94.6, 5.4, bay == 4 ? 14 : 8.6)
                if bay != 4 { context.westAfricaBoxes(ink.leaf, [.westAfrica(left - 1.8, 94.6, 1.8, 8.6)]) }
            }
            context.westAfricaBoxes(ink.pale, (0..<11).map { .westAfrica(91.4 + Double($0) * 12.8, 90, 1.7, 19) })
            context.westAfricaBoxes(
                ink.pale,
                [.westAfrica(91, 101.6, 129, 1.3), .westAfrica(91, 104.8, 129, 1.3), .westAfrica(89, 108, 131, 2)])
            context.westAfricaShape(ink.roof, [(84, 92), (98, 78), (220, 78), (220, 92)])
            context.westAfricaShape(ink.westAfricaClay, [(98, 78), (220, 78), (220, 80), (96, 80)])
            context.westAfricaBoxes(
                ink.westAfricaClayShade, (0..<11).map { .westAfrica(100 + Double($0) * 11.6, 80, 0.8, 12) })
            context.westAfricaBox(ink.westAfricaClayShade, 84, 91, 136, 1.6)
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.mid, [(48, 131), (62, 115.6), (220, 115.6), (220, 131)])
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(92, 118, 26, 0.9), .westAfrica(132, 119, 34, 0.9), .westAfrica(182, 118, 24, 0.9),
                    .westAfrica(150, 121.4, 16, 0.9),
                ])
            context.westAfricaCurve(
                ink.westAfricaThatchShade, [(164, 119), (184, 121.4), (206, 118.4), (198, 124), (174, 124.4)])
            context.westAfricaCurve(ink.westAfricaThatch, [(168, 120.4), (184, 122.2), (202, 119.8), (185, 121)])
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(18, 133), (40, 126), (70, 121.4), (104, 122), (140, 126), (226, 125), (226, 136)])
            context.westAfricaCurve(
                ink.leaf, [(60, 134), (92, 127.4), (140, 129), (180, 126.6), (226, 127), (226, 136)])
            context.westAfricaBanana(206, base: 129, height: 32, ink)
            context.westAfricaGrass(
                ink.westAfricaForest, [(148, 129.6, 7), (160, 130, 5), (190, 130, 7), (122, 130, 5)])
            context.ground(ink)
        }
    }

    extension NativeGabonScene {
        static let mandrill: NativeCountryTravel = { context, ink, travel in
            let ape = context.westAfricaLocal(9 + 52 * travel, 129, scale: 1.06)
            let fur = ink.ridge, dark = ink.deep
            ape.westAfricaWalk(dark, hoof: ink.ground, [(8, -11, 2.5), (26.6, -14, -0.8)], width: 3.2, travel)
            ape.westAfricaLine(fur, 1.7, [(3, -18.6), (1, -21.6), (1.6, -24)])
            ape.westAfricaCurve(
                fur,
                [
                    (1.6, -15), (3.4, -19), (9, -21), (16, -23.6), (22, -28), (27, -31.4), (31, -30), (33, -22),
                    (31, -14.6), (25, -11.6), (17, -10.4), (10, -10), (5, -9), (2, -11),
                ])
            ape.westAfricaCurve(ink.westAfricaClay, [(1.4, -14.6), (2.6, -18), (5.4, -18.6), (6, -14), (3.6, -10.4)])
            ape.westAfricaCurve(ink.slope, [(5, -18.4), (8, -17.4), (8, -12.4), (5, -11), (5.8, -14.4)])
            ape.westAfricaWalk(fur, hoof: ink.ground, [(5.4, -12, -0.7), (23.6, -16, 0.8)], width: 3.8, travel)
            ape.westAfricaCurve(ink.stone, [(13, -11.6), (18, -13.4), (23, -12.4), (19, -10.4)])
            ape.westAfricaCurve(dark, [(24, -28), (26.4, -33.6), (30.6, -36), (33, -32.6), (32.4, -26), (28, -23)])
            ape.westAfricaCurve(ink.accent, [(27, -26), (31, -24.6), (36, -18.8), (34, -13), (31, -11.4), (28.2, -17)])
            ape.westAfricaCurve(
                dark, [(30, -33), (34, -32), (37.6, -27), (41, -20.8), (39.6, -17.8), (34.6, -18), (31, -23)])
            ape.westAfricaCurve(ink.pale, [(33.2, -26.6), (36, -26.4), (39.2, -20.8), (37.6, -19.2), (34.4, -21)])
            for shift in [0.0, 1.7] {
                ape.westAfricaLine(
                    ink.mid, 0.8, [(33.8 + shift * 0.4, -24.6 + shift), (37 + shift * 0.4, -20.8 + shift * 0.4)])
            }
            ape.westAfricaLine(ink.roof, 1.9, [(35.4, -29), (38.2, -25), (40.6, -20.8)])
            ape.westAfricaOval(ink.roof, 39.2, -22, 2.8, 2.8)
            ape.westAfricaDots(ink.pale, [(33.8, -29, 1)])
            ape.westAfricaDots(ink.ground, [(34, -29, 0.6)])
            ape.westAfricaCurve(fur, [(28.4, -29), (30, -30.4), (31.2, -28.4), (30, -26.4), (28.4, -27)])
        }
    }
#endif
