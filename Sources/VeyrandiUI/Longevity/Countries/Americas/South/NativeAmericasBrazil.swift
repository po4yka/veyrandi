#if os(iOS)
    import SwiftUI

    enum NativeBrazilScene {
        static let bay: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 199, y: 40), radius: 13, ink)
            context.americasLand(
                ink.haze,
                [(98, 112), (106, 90), (114, 78), (120, 88), (130, 96), (178, 96), (192, 80), (204, 74), (224, 84)])
            context.americasLand(ink.stone, [(176, 112), (194, 92), (208, 88), (224, 92)])
            context.americasShape(ink.mid, [(20, 132), (34, 109), (222, 109), (222, 132)])
        }

        static let sugarloaf: NativeCountryDrawing = { context, ink in
            context.americasSmooth(
                ink.mid,
                [
                    (118, 112), (124, 96), (128, 76), (131, 54), (135, 35), (142, 21), (152, 14), (163, 15), (173, 25),
                    (181, 41), (188, 60), (195, 78), (203, 94), (212, 112),
                ])
            context.americasSmooth(
                ink.ridge,
                [
                    (164, 112), (170, 88), (166, 66), (170, 46), (163, 30), (156, 18), (163, 16), (173, 25), (181, 41),
                    (188, 60), (195, 78), (203, 94), (212, 112),
                ])
            for (color, points): (Color, NativeAmericasPoints) in [
                (ink.slope, [(140, 28), (147, 21), (148, 30), (142, 46), (138, 64), (135, 60)]),
                (ink.slope, [(150, 36), (155, 34), (156, 50), (152, 70), (153, 90), (148, 86), (146, 62)]),
                (ink.slope, [(134, 72), (138, 74), (138, 90), (134, 100), (130, 92)]),
                (ink.mid, [(178, 48), (184, 62), (190, 80), (186, 84), (180, 68)]),
                (ink.leaf, [(143, 19), (152, 13), (163, 14), (171, 21), (164, 21), (156, 18), (150, 20)]),
                (ink.americasLeafShade, [(166, 34), (172, 40), (178, 54), (172, 52)]),
                (ink.americasLeafShade, [(184, 74), (192, 78), (200, 92), (190, 90)]),
            ] { context.americasBlob(color, points) }
            context.americasBox(ink.pale, 143, 11.4, 15, 4.6)
            context.americasBox(ink.ridge, 144.4, 12.6, 12, 1.6)
            context.americasBox(ink.stone, 142, 15.4, 17, 1.4)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (116, 98, 15), (128, 94, 17), (142, 97, 17), (156, 95, 18), (172, 97, 18), (188, 96, 18),
                    (204, 98, 18), (218, 97, 18),
                ],
                floor: 113)
            urca(&context, ink)
        }

        private static func urca(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasSmooth(
                ink.slope, [(32, 113), (40, 104), (48, 94), (57, 87), (70, 86), (84, 89), (98, 98), (112, 113)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(48, 97, 12), (58, 91, 14), (70, 89, 14), (82, 92, 15), (94, 99, 14), (104, 104, 12), (40, 104, 11)],
                floor: 113)
            context.americasBox(ink.pale, 56, 85, 18, 7)
            context.americasBox(ink.stone, 68, 85, 6, 7)
            context.americasBox(ink.ridge, 57.4, 87, 10, 2.6)
            context.americasBox(ink.roof, 54.6, 83.4, 20.6, 2)
            for drop in [0.0, 3.4] {
                context.americasBend(
                    ink.ridge, 0.9, [(66, 82.6 + drop * 0.6), (106, 58 + drop), (146, 13.6 + drop * 0.4)])
            }
        }

        static let promenade: NativeCountryDrawing = { context, ink in
            context.americasRipples(ink.pale, [(44, 115.4, 14), (84, 115, 22), (126, 113, 14), (170, 116, 18)])
            yacht(&context, ink, CGPoint(x: 126, y: 118), scale: 0.62)
            yacht(&context, ink, CGPoint(x: 158, y: 119), scale: 0.8)
            context.americasLand(ink.pale, [(20, 132), (34, 121), (60, 119), (222, 119)])
            var local = context
            local.clip(to: .americasSlope([(24, 132), (36, 122.4), (60, 120.4), (222, 120.4)], floor: 132))
            for row in 0..<3 {
                let top = 121.4 + Double(row) * 3.4
                local.americasBend(
                    ink.deep, 1.7,
                    stride(from: 14.0, through: 232, by: 9).enumerated().map {
                        ($0.element, top + ($0.offset % 2 == 0 ? -1.9 : 1.9))
                    })
            }
            context.americasPalm(ink, CGPoint(x: 188, y: 122), height: 40, lean: -7)
            context.americasPalm(ink, CGPoint(x: 206, y: 122), height: 54, lean: 4)
            for left in [185.0, 203.0] { context.americasPill(ink.americasSand, left, 120.6, 6.4, 2.4) }
            context.ground(ink)
        }

        private static func yacht(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint, scale: Double
        ) {
            let local = context.americasPlaced(place, scale: scale)
            local.americasShape(ink.pale, [(-7, -3), (8, -3), (5, 0.6), (-5, 0.6)])
            local.americasShape(ink.pale, [(0.6, -4), (0.6, -20), (7, -4)])
            local.americasShape(ink.stone, [(-0.6, -4), (-0.6, -17), (-5.4, -4)])
        }

        static let cableCar: NativeCountryTravel = { context, ink, travel in
            let part = 0.06 + 0.5 * travel, rest = 1 - part
            let place = CGPoint(
                x: rest * rest * 66 + 2 * rest * part * 106 + part * part * 146,
                y: rest * rest * 82.6 + 2 * rest * part * 58 + part * part * 13.6)
            let grip = context.americasPlaced(place, turn: -34 - part * 14)
            grip.americasBox(ink.ridge, -6, -1.4, 12, 2.4)
            for left in [-5.4, -1.2, 3.0] { grip.americasOval(ink.deep, left, -2.6, 2.6, 2.6) }
            let local = context.americasPlaced(place, turn: sin(travel * 13) * 4)
            local.americasLine(ink.ridge, 1.5, [(0, 0), (-3.4, 9), (-6, 12)])
            local.americasLine(ink.ridge, 1.5, [(0, 0), (3.4, 9), (6, 12)])
            local.americasShape(ink.stone, [(-10, 12.6), (-7.4, 10.4), (7.4, 10.4), (10, 12.6)])
            local.americasBlob(
                ink.accent,
                [
                    (-12, 13), (-12.6, 12), (0, 12), (12.6, 12), (13.6, 20), (11.6, 28), (0, 29.4), (-11.6, 28),
                    (-13.6, 20),
                ])
            local.americasShape(
                ink.deep, [(-12, 14.4), (12, 14.4), (12.4, 21.6), (-12.4, 21.6)])
            for left in [-8.4, -3.4, 1.8, 6.8] { local.americasBox(ink.pale, left, 14.4, 1.3, 7.2) }
            local.americasShape(ink.slope, [(-7, 14.4), (-3.4, 14.4), (-6, 21.6), (-7, 21.6)])
            local.americasBox(ink.roof, -11.6, 24, 23.2, 1.6)
        }
    }
#endif
