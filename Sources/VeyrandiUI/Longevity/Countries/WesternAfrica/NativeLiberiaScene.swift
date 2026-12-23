#if os(iOS)
    import SwiftUI

    enum NativeLiberiaScene {
        static let cape: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope,
                [(74, 138), (96, 98), (116, 76), (138, 62), (162, 56), (190, 40), (214, 34), (240, 36), (240, 140)])
            context.westAfricaCurve(
                ink.mid, [(96, 138), (124, 104), (150, 86), (176, 80), (206, 62), (240, 56), (240, 140)])
            context.westAfricaShape(ink.mid, [(30, 132), (46, 104), (110, 104), (122, 132)])
            for (left, top, width) in [(48.0, 109.0, 30.0), (40.0, 116.0, 40.0), (86.0, 112.0, 20.0)] {
                context.westAfricaCurve(
                    ink.pale,
                    [
                        (left, top + 2.4), (left + width * 0.3, top - 1), (left + width, top + 1),
                        (left + width * 0.5, top + 1.8),
                    ])
            }
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.westAfricaClayShade, 186, 36, 8, 20)
            context.westAfricaBox(ink.stone, 128, 64, 76, 53)
            for (top, height) in [(66.0, 21.0), (92.0, 25.0)] {
                for left in [134.0, 151.0, 174.0, 191.0] {
                    context.westAfricaBox(ink.deep, left, top + 4, 7, height - 10)
                    context.westAfricaBox(ink.leaf, left - 2.6, top + 4, 2.4, height - 10)
                    context.westAfricaBox(ink.leaf, left + 7.2, top + 4, 2.4, height - 10)
                }
                context.westAfricaBox(ink.deep, 162.6, top + 3, 7, height - 3)
            }
            for (rail, floor) in [(80.0, 87.0), (109.0, 116.0)] {
                context.westAfricaBox(ink.pale, 122, rail, 88, 1.4)
                for post in 0..<22 { context.westAfricaBox(ink.pale, 123 + Double(post) * 4, rail, 0.9, floor - rail) }
                context.westAfricaBox(ink.pale, 120, floor, 92, 3)
            }
            for post in 0..<6 { context.westAfricaBox(ink.pale, 122 + Double(post) * 17, 60, 2.6, 58) }
            context.westAfricaShape(ink.roof, [(116, 63), (134, 40), (198, 40), (216, 63)])
            for rib in 0..<10 {
                let part = Double(rib) / 9
                context.westAfricaLine(ink.westAfricaClayShade, 0.8, [(134 + part * 64, 40), (116 + part * 100, 63)])
            }
            context.westAfricaBox(ink.pale, 158, 47, 16, 13)
            context.westAfricaShape(ink.westAfricaClayShade, [(155, 48), (166, 37), (177, 48)])
            context.westAfricaBox(ink.deep, 162.6, 50, 6.8, 8)
            for left in [122.0, 139.0, 156.0, 173.0, 190.0, 206.0] {
                context.westAfricaBox(ink.westAfricaClay, left, 119, 5, 11)
            }
            context.westAfricaShape(ink.haze, [(160, 119), (172, 119), (176, 130), (156, 130)])
            for step in 0..<3 {
                context.westAfricaBox(
                    ink.mid, 159 - Double(step) * 1.2, 121.6 + Double(step) * 3, 14 + Double(step) * 2.4, 0.9)
            }
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.palm(112, base: 130, height: 58, lean: -8, ink)
            context.palm(104, base: 130, height: 36, lean: -5, ink)
            for (left, width) in [(118.0, 14.0), (134.0, 16.0), (180.0, 15.0), (196.0, 18.0), (210.0, 16.0)] {
                context.westAfricaOval(ink.leaf, left, 130 - width * 0.66, width, width)
                context.disc(CGPoint(x: left + width * 0.36, y: 133 - width * 0.4), 1.1, ink.roof)
                context.disc(CGPoint(x: left + width * 0.7, y: 131 - width * 0.4), 1.1, ink.roof)
            }
            context.ground(ink)
        }

        static func hippo(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(26 + 34 * travel, 129)
            local.westAfricaLegs(ink.deep, [(9, -7, 2.4), (25, -7, 0.6)], width: 4.4, reach: 1.6, travel)
            local.westAfricaLegs(
                ink.westAfricaThatchShade, [(5, -8, 0.4), (28, -8, 2.8)], width: 4.8, reach: 1.6, travel)
            local.westAfricaCurve(
                ink.westAfricaThatchShade,
                [
                    (0, -11), (3, -18), (12, -21), (23, -19.6), (30, -20), (36, -21), (42, -16.4), (43.6, -11.4),
                    (40, -8.6), (33, -9.4), (27, -6), (14, -4.6), (4, -5.6),
                ])
            local.westAfricaCurve(
                ink.westAfricaThatch, [(37, -13), (42, -15), (43.6, -11.4), (40, -8.6), (34.4, -9.6)])
            local.westAfricaOval(ink.westAfricaThatch, 30.4, -23.4, 3, 3.6)
            local.disc(CGPoint(x: 36, y: -17), 0.9, ink.deep)
            local.disc(CGPoint(x: 41.6, y: -13.4), 0.6, ink.deep)
            local.westAfricaLine(ink.westAfricaThatchShade, 1.3, [(0.4, -13), (-1.6, -9)])
        }
    }
#endif
