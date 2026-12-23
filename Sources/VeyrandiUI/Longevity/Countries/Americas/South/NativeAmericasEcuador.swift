#if os(iOS)
    import SwiftUI

    enum NativeEcuadorScene {
        static let ocean: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 92, y: 38), radius: 12, ink)
            context.americasLand(
                ink.haze,
                [(46, 104), (70, 94), (88, 82), (98, 84), (120, 98), (150, 92), (176, 74), (190, 76), (224, 92)],
                floor: 106)
            context.americasShape(ink.mid, [(16, 132), (32, 104), (220, 104), (220, 132)])
            context.americasRipples(ink.pale, [(44, 108, 16), (76, 111, 20), (52, 115, 12), (96, 107, 10)])
        }

        static let pinnacle: NativeCountryDrawing = { context, ink in
            let light = ink.americasSand.mix(with: ink.slope, by: 0.5), rust = ink.americasSandShade
            context.americasLand(
                light, [(150, 106), (164, 92), (180, 74), (194, 62), (208, 58), (224, 62)], floor: 107)
            context.americasLand(rust, [(182, 107), (192, 86), (200, 66), (208, 59), (224, 62)], floor: 107)
            context.americasShape(rust, [(166, 106), (182, 80), (190, 70), (184, 92), (174, 108)])
            context.americasShape(light, [(204, 106), (208, 78), (213, 66), (214, 92), (211, 108)])
            context.americasShape(
                ink.mid,
                [
                    (114, 107), (117, 94), (121, 85), (119.6, 74), (124, 63), (123, 52), (127.4, 42), (127.6, 31),
                    (132, 22),
                    (138, 12), (143, 17), (145, 27), (150, 36), (151, 46), (157, 55), (159, 66), (166, 76), (169, 86),
                    (179, 96), (186, 107),
                ])
            faces(&context, ink)
            context.americasPill(ink.pale, 100, 105, 60, 2)
            context.americasPill(ink.pale, 132, 108, 42, 1.6)
            context.americasStones(ink, [(92, 107, 13), (103, 108, 9)])
        }

        private static func faces(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let lit: [NativeAmericasPoints] = [
                [(133, 22), (138, 12), (139, 26), (134, 38), (128, 44), (128, 31)],
                [(123, 52), (127, 46), (133, 50), (129, 62), (123, 70), (124, 63)],
                [(119.6, 74), (124, 72), (130, 78), (126, 90), (118.6, 91), (121, 85)],
                [(117, 94), (122, 95), (124, 107), (114, 107)], [(136, 44), (141, 40), (142, 56), (136, 64)],
            ]
            for face in lit { context.americasShape(ink.slope, face) }
            let dark: [NativeAmericasPoints] = [
                [(138, 12), (143, 17), (145, 27), (150, 36), (151, 46), (144, 42), (141, 28)],
                [(146, 46), (157, 55), (159, 66), (166, 76), (158, 80), (150, 66)],
                [(154, 80), (169, 86), (179, 96), (186, 107), (160, 107), (156, 94)],
                [(137, 70), (145, 62), (150, 76), (148, 90), (140, 84)],
            ]
            for face in dark { context.americasShape(ink.ridge, face) }
            for crack: NativeAmericasPoints in [
                [(144, 54), (147, 68), (146, 82), (150, 98)], [(132, 66), (134, 80), (131, 94)],
            ] { context.americasLine(ink.deep, 1.2, crack) }
            for (left, top, width) in [
                (130.0, 56.0, 7.0), (128.0, 84.0, 9.0), (148.0, 57.0, 7.0), (153.0, 76.0, 9.0), (131.0, 34.0, 5.0),
            ] {
                context.americasBox(ink.mid, left, top, width, 1.1)
            }
        }

        static let lava: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.ridge, [(18, 132), (44, 124), (92, 120), (142, 118), (180, 112), (222, 108)])
            context.americasLand(
                ink.americasSand, [(30, 132), (62, 126.4), (112, 124.6), (162, 125), (222, 122)])
            context.americasStones(ink, [(142, 120, 14), (154, 121, 9), (52, 126, 8), (170, 118, 12)])
            opuntia(&context, ink, center: 199, base: 118, scale: 1)
            context.americasGrass(ink.leaf, [(182, 119, 6), (214, 118, 6)])
            context.ground(ink)
        }

        private static func opuntia(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, scale: Double
        ) {
            let trunk = ink.americasWood
            context.americasShape(
                trunk, [(center - 3, base), (center - 2, base - 26), (center + 2, base - 26), (center + 3.4, base)])
            context.americasShape(
                ink.americasSandShade,
                [(center + 0.6, base), (center + 0.6, base - 26), (center + 2, base - 26), (center + 3.4, base)])
            for (left, top, turn) in [
                (-10.0, -32.0, -52.0), (-14.0, -42.0, -18.0), (-4.0, -36.0, -16.0), (9.0, -33.0, 48.0),
                (13.0, -43.0, 16.0),
                (3.0, -47.0, 6.0), (-6.0, -51.0, -20.0),
            ] {
                let pad = context.americasPlaced(CGPoint(x: center + left, y: base + top), turn: turn)
                pad.americasOval(ink.americasLeafShade, -4.6, -7, 9.6, 14)
                pad.americasOval(ink.leaf, -4.8, -7, 7.6, 13)
                for spot in [(-2.2, -3.4), (0.4, 0.2), (-2.4, 2.8)] {
                    pad.americasBox(ink.americasLeafLight, spot.0, spot.1, 1, 1)
                }
                if turn > 0 { pad.americasOval(ink.accent, -1.4, -9, 2.8, 3.4) }
            }
        }

        static let tortoise: NativeCountryTravel = { context, ink, travel in
            let distance = 40 * travel, skin = ink.stone, dark = ink.slope
            let local = context.americasPlaced(CGPoint(x: 42 + distance, y: 128))
            let legs = [(32.0, 0.5, dark), (9.0, 0.0, dark), (28.0, 0.0, skin), (12.0, 0.5, skin)]
            for (hip, phase, color) in legs.prefix(2) {
                let step = NativeAmericasGait.step(distance, stride: 3.4, phase: phase, lift: 1.8)
                leg(local, ink, hip: hip, step: step, color: color)
            }
            local.americasBlob(
                skin,
                [
                    (30, -10), (35, -16), (39, -21), (43, -23.6), (48, -22.6), (49.6, -19.6), (47, -17.4), (43.6, -17),
                    (40, -11), (35, -6),
                ])
            local.americasShape(dark, [(44, -18.4), (49.4, -19), (47.6, -17), (44, -16.8)])
            local.disc(CGPoint(x: 45.6, y: -20.8), 0.8, ink.deep)
            for offset in [36.4, 38.8] { local.americasLine(dark, 0.8, [(offset, -16.4), (offset + 2.6, -11.6)]) }
            local.americasShape(skin, [(0.4, -8.6), (-3.4, -5), (3, -5.6)])
            shell(local, ink)
            for (hip, phase, color) in legs.suffix(2) {
                let step = NativeAmericasGait.step(distance, stride: 3.4, phase: phase, lift: 1.8)
                leg(local, ink, hip: hip, step: step, color: color)
            }
        }

        private static func leg(
            _ context: GraphicsContext, _ ink: NativeCountryInk, hip: Double, step: CGPoint, color: Color
        ) {
            let foot = hip + step.x
            context.americasBlob(
                color,
                [
                    (hip - 4, -11), (hip + 4, -11), (hip + 4.6, -6), (foot + 3.8, step.y - 2), (foot + 4.2, step.y),
                    (foot - 3.6, step.y), (foot - 3.4, step.y - 3), (hip - 4.4, -6),
                ])
            for toe in [-1.8, 0.8, 3.2] { context.americasBox(ink.deep, foot + toe - 0.6, step.y - 1.3, 1.2, 1.3) }
        }

        private static func shell(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let horn = ink.americasWood, light = ink.accent.mix(with: ink.stone, by: 0.5)
            context.americasBlob(
                horn,
                [
                    (-1, -7), (0.6, -15), (6, -24), (14, -28.6), (23, -28.4), (31, -24), (36, -18), (37.4, -12),
                    (34, -8.4), (26, -6.6), (14, -6), (4, -5.6),
                ])
            let plates: [NativeAmericasPoints] = [
                [(9, -23.4), (15, -26), (17.4, -21), (13, -16), (6.4, -17.4)],
                [(17, -26.4), (24, -25.6), (26, -20.6), (19.6, -20.6)],
                [(26, -24.8), (31, -21), (33, -16.4), (27.6, -16.8), (28, -20.6)],
                [(15, -15.6), (19, -19), (26, -19), (26, -13.8), (18, -12.4)],
                [(4.4, -16), (11.6, -14.6), (15.4, -11.6), (4, -10.6)],
                [(27.8, -15), (33.4, -14.8), (32, -11.4), (27.6, -12)],
            ]
            for plate in plates { context.americasShape(light, plate) }
            for index in 0..<8 {
                context.americasShape(
                    ink.ridge,
                    [
                        (1 + Double(index) * 4.3, -9.2), (4.4 + Double(index) * 4.3, -9.4),
                        (3.8 + Double(index) * 4.3, -6.6), (1.4 + Double(index) * 4.3, -6.4),
                    ])
            }
        }
    }
#endif
