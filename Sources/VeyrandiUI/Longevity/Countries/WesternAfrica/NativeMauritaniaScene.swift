#if os(iOS)
    import SwiftUI

    enum NativeMauritaniaScene {
        static let dunes: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 112, y: 48), radius: 15, ink)
            context.westAfricaCurve(
                ink.westAfricaSand,
                [
                    (34, 135), (54, 112), (76, 94), (92, 84), (104, 82), (118, 90), (134, 88), (160, 76), (190, 68),
                    (206, 66), (226, 72), (226, 126), (120, 130),
                ])
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(104, 82), (118, 90), (132, 92), (146, 104), (140, 122), (112, 120), (118, 108), (106, 96), (110, 90)])
            context.westAfricaCurve(
                ink.westAfricaSandShade, [(206, 66), (226, 72), (226, 100), (206, 98), (212, 86), (202, 76)])
            for (left, top, width, height) in [
                (116.0, 88.0, 14.0, 20.0), (128, 83, 12, 26), (178, 84, 16, 26), (192, 78, 18, 32), (208, 86, 14, 24),
            ] {
                context.westAfricaBox(ink.westAfricaClayShade, left, top, width, height)
                context.westAfricaBox(ink.roof, left, top, width * 0.6, height)
                context.westAfricaBoxes(ink.deep, [.westAfrica(left + width * 0.22, top + 5, 2, 3)])
                context.westAfricaBoxes(
                    ink.westAfricaClay,
                    (0..<3).map { .westAfrica(left + Double($0) * width / 3, top - 1.6, width / 5, 1.6) })
            }
        }

        static let minaret: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.westAfricaSandShade, 92, 94, 56, 22)
            context.westAfricaBox(ink.westAfricaSand, 92, 94, 46, 22)
            context.westAfricaBox(ink.westAfricaClay, 90, 92.4, 58, 2.2)
            context.westAfricaLancets(
                ink.deep, (0..<3).map { .westAfrica(109 + Double($0) * 11, 101, 6.4, 13) }, pointed: false)
            for step in 0..<6 {
                context.westAfricaBox(
                    ink.pale, 92 + Double(step) * 2.4, 113 - Double(step) * 3.4, 15 - Double(step) * 2.4, 3.6)
            }
            context.westAfricaShape(ink.roof, [(143, 116), (148.6, 38), (169.4, 38), (175, 116)])
            context.westAfricaShape(ink.westAfricaClayShade, [(164, 116), (162.4, 38), (169.4, 38), (175, 116)])
            courses(context, ink)
            context.westAfricaBox(ink.westAfricaClayShade, 147.4, 44.6, 23.2, 1.6)
            context.westAfricaBox(ink.westAfricaClay, 147, 36.4, 24, 2.2)
            context.westAfricaBoxes(ink.roof, (0..<3).map { .westAfrica(153.6 + Double($0) * 4.2, 33.6, 2.4, 3) })
            for left in [147.6, 165.8] {
                context.westAfricaShape(
                    ink.roof, [(left, 37), (left + 0.8, 29.4), (left + 3.8, 29.4), (left + 4.6, 37)])
                context.westAfricaOval(ink.pale, left + 0.9, 25.4, 2.8, 4.4)
            }
            context.westAfricaBoxes(
                ink.deep, [.westAfrica(155, 51, 2, 5), .westAfrica(154.8, 64, 2.2, 5), .westAfrica(154.6, 78, 2.4, 5)])
            context.westAfricaShape(ink.westAfricaSand, [(144.4, 97), (173.6, 97), (175, 116), (143, 116)])
            context.westAfricaShape(ink.westAfricaSandShade, [(164.4, 97), (173.6, 97), (175, 116), (164.6, 116)])
            context.westAfricaBox(ink.westAfricaThatchShade, 151.6, 102, 7.4, 14)
            context.westAfricaBox(ink.westAfricaThatch, 152.8, 103.4, 2, 12.6)
        }

        static let wall: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSand, [(30, 133), (52, 122), (80, 115.6), (120, 114), (170, 115), (226, 112), (226, 136)])
            context.westAfricaCurve(
                ink.westAfricaSandShade, [(82, 116), (104, 119), (96, 125), (120, 132), (70, 132), (84, 124)])
            context.westAfricaPalm(203, base: 122, height: 52, lean: 4, ink)
            context.westAfricaPalm(196, base: 122, height: 36, lean: -4, ink)
            context.westAfricaBox(ink.westAfricaClayShade, 138, 118, 82, 11)
            for row in 0..<3 {
                for stone in 0..<11 {
                    let wide = 5.6 + Double((stone * 5 + row * 3) % 4) * 0.7
                    let left = 137.4 + Double(stone) * 7.8 + Double(row % 2) * 3
                    context.westAfricaOval(
                        (stone + row).isMultiple(of: 3) ? ink.westAfricaClay : ink.roof, left,
                        115.4 + Double(row) * 4.4, wide + 1.2, 4.6)
                }
            }
            context.westAfricaGrass(ink.leaf, [(124, 128, 6), (131, 130, 6), (62, 126, 4)])
            context.ground(ink)
        }

        private static func courses(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            var light = Path(), dark = Path()
            for row in 0..<17 {
                let top = 47.6 + Double(row) * 2.95, reach = 10.4 + (top - 38) * 0.071
                let start = 159.8 - reach + Double(row % 2) * 0.4 * reach * 0.4, limit = 158.4 + reach
                for stone in 0..<5 where (stone * 2 + row) % 3 != 0 {
                    let left = start + Double(stone) * reach * 0.4
                    let frame = CGRect.westAfrica(left, top, min(reach * 0.31, limit - left), 1.7)
                    if left > 162.4 { dark.addRect(frame) } else { light.addRect(frame) }
                }
            }
            context.fill(light, with: .color(ink.westAfricaClay))
            context.fill(dark, with: .color(ink.roof))
        }

        static let fennec: NativeCountryTravel = { context, ink, travel in
            let fox = context.westAfricaLocal(15 + 42 * travel, 129, scale: 1.12)
            let coat = ink.westAfricaThatch, shade = ink.westAfricaThatchShade
            fox.westAfricaWalk(shade, hoof: ink.deep, [(9.4, -7.4, 2.2), (22, -7.8, -1)], width: 1.9, travel)
            fox.westAfricaCurve(
                shade, [(7, -11.6), (2, -11), (-4, -7.4), (-9, -4.6), (-7, -2.4), (-1, -3.4), (4, -6), (7.6, -8)])
            fox.westAfricaCurve(ink.deep, [(-9.6, -5), (-6.6, -6), (-4.8, -3), (-7, -2)])
            fox.westAfricaCurve(
                ink.westAfricaSandShade, [(30, -20), (30.4, -28.4), (33, -31), (34.4, -26), (32.6, -19)])
            fox.westAfricaCurve(
                coat,
                [
                    (5.4, -10), (9, -13), (15, -12.6), (21, -13.4), (25, -17), (28.6, -18), (30, -14), (27, -9.4),
                    (22, -6.8), (14, -7.2), (8, -5.8),
                ])
            fox.westAfricaCurve(ink.pale, [(28, -13), (27, -9), (22, -6.6), (15, -7), (21, -8.8), (25, -12)])
            fox.westAfricaWalk(coat, hoof: ink.deep, [(7.4, -9, -0.9), (24, -9, 0.7)], width: 2.3, travel)
            fox.westAfricaCurve(
                coat,
                [(25.4, -17), (27.6, -21), (32, -21), (35, -18), (39.6, -14.4), (38.6, -13), (33, -12.6), (28, -13)])
            fox.westAfricaCurve(ink.pale, [(32, -15), (36, -14.6), (39, -14), (38, -12.8), (33, -12.4), (29, -13)])
            fox.westAfricaCurve(coat, [(26.4, -19), (22, -25), (21.4, -30.6), (26, -28.6), (30, -24), (31, -20)])
            fox.westAfricaCurve(
                ink.westAfricaSandShade, [(27.4, -20.4), (24, -25), (23, -28.4), (26, -26.6), (28.8, -23)])
            fox.westAfricaDots(ink.ground, [(33.4, -17.2, 0.9), (39.4, -14.2, 0.9)])
        }
    }
#endif
