#if os(iOS)
    import SwiftUI

    enum NativeAngolaScene {
        static let falls: NativeCountryDrawing = { context, ink in
            for (center, size) in [
                (96.0, 9.0), (106.0, 12.0), (118.0, 9.0), (128.0, 13.0), (141.0, 10.0), (152.0, 14.0), (166.0, 11.0),
                (178.0, 15.0), (192.0, 11.0), (204.0, 16.0), (217.0, 13.0),
            ] {
                let base = 52 - (center - 96) * 0.13
                context.westAfricaOval(ink.leaf, center - size * 0.62, base - size, size * 1.24, size * 1.5)
            }
            context.westAfricaShape(
                ink.ridge,
                [
                    (44, 132), (60, 110), (67, 84), (79, 60), (94, 50), (124, 45), (160, 40), (220, 35), (220, 132),
                ])
            context.westAfricaShape(ink.mid, [(44, 132), (60, 110), (67, 84), (79, 60), (94, 50), (90, 80), (84, 132)])
            for (left, top, width) in [
                (92.0, 51.0, 7.0), (103.0, 48.5, 4.0), (111.0, 47.0, 15.0), (130.0, 44.0, 5.0), (139.0, 43.0, 21.0),
                (164.0, 39.6, 6.0), (174.0, 39.0, 18.0), (196.0, 37.0, 5.0), (205.0, 36.2, 15.0),
            ] {
                context.westAfricaShape(
                    ink.pale,
                    [(left, top), (left + width, top - width * 0.08), (left + width + 1.4, 114), (left - 1.4, 114)])
                for strand in 0..<Int(width / 5) {
                    let start = left + 2.6 + Double(strand) * 5
                    context.westAfricaShape(
                        ink.stone,
                        [(start, top + 5), (start + 1.1, top + 5), (start + 1.9, 108), (start - 0.4, 108)])
                }
            }
        }

        static let pool: NativeCountryDrawing = { context, ink in
            for (center, top, width) in [
                (92.0, 107.0, 26.0), (118.0, 103.0, 30.0), (148.0, 104.0, 34.0), (182.0, 102.0, 32.0),
                (212.0, 104.0, 30.0),
            ] {
                context.westAfricaOval(ink.haze, center - width / 2, top, width, 20)
            }
            context.westAfricaShape(ink.mid, [(36, 132), (58, 116), (220, 114), (220, 132)])
            for (left, top, width) in [(84.0, 119.0, 16.0), (124.0, 122.0, 18.0), (112.0, 117.4, 10.0)] {
                context.westAfricaBox(ink.pale, left, top, width, 0.9)
            }
        }

        static let bank: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.ridge, [(140, 134), (152, 124), (164, 119), (180, 120), (200, 114), (226, 112), (226, 136)])
            for (center, height, lean) in [(176.0, 40.0, -5.0), (206.0, 52.0, 4.0)] {
                context.palm(center, base: 126, height: height, lean: lean, ink)
            }
            for (left, top, width) in [(152.0, 118.0, 18.0), (166.0, 114.0, 16.0), (190.0, 116.0, 24.0)] {
                context.westAfricaOval(ink.leaf, left, top, width, 18)
            }
            context.ground(ink)
        }

        static func sable(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(26 + 72 * travel, 129, scale: 1.12)
            local.westAfricaLegs(
                ink.ridge, [(5.6, -12, 2.4), (22, -12, 0.7)], width: 2.4, reach: 2.6, travel)
            local.westAfricaLegs(ink.deep, [(3, -13, 0.4), (24, -13, 2.9)], width: 2.7, reach: 2.6, travel)
            local.westAfricaCurve(
                ink.deep,
                [
                    (0.4, -17), (6, -20), (15, -19.6), (22, -22.4), (27, -27), (31, -28), (36.4, -23.4), (35, -21.6),
                    (31, -22.4), (27.6, -17.4), (25, -11.6), (13, -10.4), (2, -11),
                ])
            local.westAfricaShape(ink.pale, [(5, -11), (14, -12.8), (23, -11.6), (13, -10)])
            local.westAfricaShape(ink.pale, [(32, -25.4), (36.2, -23.4), (35.2, -21.9), (32.4, -23)])
            local.westAfricaLine(ink.deep, 1, [(0.6, -17), (-1.6, -13), (-1.2, -8)])
            local.westAfricaLine(
                ink.accent, 1.7, [(30.4, -27.6), (29.4, -34.6), (24, -39.6), (16.4, -39.4), (11, -35.4)])
            local.westAfricaShape(ink.deep, [(29.6, -27), (26.4, -29.4), (28.6, -26)])
        }
    }
#endif
