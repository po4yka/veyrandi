#if os(iOS)
    import SwiftUI

    enum NativeMaliScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 52), radius: 16, ink)
            for (left, top, width) in [(70.0, 98.0, 18.0), (84.0, 90.0, 20.0), (102.0, 95.0, 16.0)] {
                context.westAfricaBox(ink.slope, left, top, width, 120 - top)
                for horn in 0..<3 {
                    context.westAfricaOval(ink.slope, left + Double(horn) * (width - 4) / 2, top - 4, 4, 8)
                }
                context.westAfricaBox(ink.mid, left + width * 0.3, top + 6, 3, 4)
                context.westAfricaBox(ink.mid, left + width * 0.62, top + 6, 3, 4)
            }
            context.westAfricaFanPalm(74, base: 118, height: 44, ink)
        }

        static let mosque: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.westAfricaClayShade, 108, 74, 112, 40)
            for index in 0..<13 {
                let center = 111 + Double(index) * 8.8
                context.westAfricaShape(
                    ink.westAfricaClay,
                    [(center - 2.4, 114), (center - 1.8, 74), (center, 64), (center + 1.8, 74), (center + 2.4, 114)])
            }
            for (center, top) in [(134.0, 38.0), (204.0, 38.0), (169.0, 28.0)] { tower(context, ink, (center, top)) }
            context.westAfricaShape(ink.stone, [(92, 122), (100, 112), (220, 112), (220, 122)])
            context.westAfricaBox(ink.pale, 99, 111, 121, 2)
            for step in 0..<3 {
                context.westAfricaBox(
                    ink.pale, 146 - Double(step) * 1.4, 113.6 + Double(step) * 2.8, 12 + Double(step) * 2.8, 1.5)
            }
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ place: (Double, Double)) {
            let (center, top) = place
            context.westAfricaShape(
                ink.roof, [(center - 12, 113), (center - 10, top), (center + 10, top), (center + 12, 113)])
            context.westAfricaShape(
                ink.westAfricaClayShade,
                [(center + 4.4, top), (center + 10, top), (center + 12, 113), (center + 5, 113)])
            for shift in [-9.4, 0.0, 9.4] {
                let lift = shift == 0 ? 15.0 : 8.0, half = shift == 0 ? 4.4 : 2.4
                context.westAfricaCurve(
                    ink.roof,
                    [
                        (center + shift - half, top + 3), (center + shift - half * 0.6, top - lift * 0.55),
                        (center + shift, top - lift), (center + shift + half * 0.6, top - lift * 0.55),
                        (center + shift + half, top + 3),
                    ])
            }
            context.westAfricaOval(ink.pale, center - 1.5, top - 18, 3, 4.2)
            for row in 0..<5 {
                let level = top + 8 + Double(row) * 12
                for stick in 0..<4 {
                    context.westAfricaBox(ink.deep, center - 8.4 + Double(stick) * 4.8, level, 2.6, 1.6)
                }
                context.westAfricaBox(ink.deep, center - 12.6 - Double(row) * 0.3, level, 2.4, 1.2)
                context.westAfricaBox(ink.deep, center + 10.2 + Double(row) * 0.3, level, 2.4, 1.2)
            }
            for row in 0..<3 {
                context.westAfricaBox(ink.deep, center - 1.4, top + 13 + Double(row) * 24, 2.8, 5)
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.water(top: 119, from: 26, ink)
            context.ground(ink)
        }

        static func pinasse(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(30 + 56 * travel, 127.6)
            local.westAfricaCurve(
                ink.westAfricaThatch, [(11, -5), (12, -13), (20, -15.4), (40, -15.4), (48, -13), (49, -5)])
            for rib in 0..<6 {
                local.westAfricaBox(ink.westAfricaThatchShade, 14.4 + Double(rib) * 6, -15, 1.2, 10)
            }
            local.westAfricaCurve(
                ink.deep,
                [(-6, -9.6), (4, -6), (30, -5), (56, -6), (68, -10), (60, -1.6), (50, 0.6), (10, 0.6), (0, -2)])
            local.westAfricaShape(ink.accent, [(4, -4.4), (57, -4.4), (55, -2), (6, -2)])
        }
    }
#endif
