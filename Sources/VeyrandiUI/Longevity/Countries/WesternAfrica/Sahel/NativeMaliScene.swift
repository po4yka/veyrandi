#if os(iOS)
    import SwiftUI

    enum NativeMaliScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade, [(36, 134), (56, 120), (80, 112), (120, 108), (226, 106), (226, 134)])
            context.westAfricaPalm(82, base: 116, height: 62, lean: -5, ink)
            context.westAfricaPalm(91, base: 114, height: 42, lean: 3, ink)
            for (left, top, width) in [(66.0, 101.0, 14.0), (78, 96, 16), (93, 99, 14)] {
                context.westAfricaBox(ink.westAfricaClay, left, top, width, 118 - top)
                context.westAfricaBox(ink.roof, left + width * 0.66, top, width * 0.34, 118 - top)
                context.westAfricaTeeth(ink.westAfricaClay, .westAfrica(left, top - 2.4, width, 2.8), count: 4)
                context.westAfricaBoxes(
                    ink.deep, [.westAfrica(left + 3, top + 5, 2.4, 3), .westAfrica(left + 7, top + 10, 3, 8)])
            }
        }

        static let mosque: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.westAfricaClayShade, 102, 66, 118, 48)
            for index in 0..<14 {
                let left = 101 + Double(index) * 8.7
                context.westAfricaShape(
                    ink.roof, [(left, 114), (left + 0.4, 66), (left + 2.4, 57), (left + 4.4, 66), (left + 5, 114)])
                context.westAfricaBox(ink.westAfricaClay, left + 0.8, 67, 1.3, 46)
            }
            for top in [72.0, 82] {
                context.westAfricaBoxes(
                    ink.westAfricaThatchShade, (0..<13).map { .westAfrica(106.6 + Double($0) * 8.7, top, 2.6, 1.4) })
            }
            minaret(context.westAfricaLocal(124, 114), ink, 0.92)
            minaret(context.westAfricaLocal(198, 114), ink, 0.92)
            minaret(context.westAfricaLocal(161, 114), ink, 1.08)
            context.westAfricaBox(ink.roof, 96, 110, 124, 10)
            context.westAfricaBox(ink.westAfricaClay, 96, 109, 124, 1.8)
            context.westAfricaBoxes(
                ink.westAfricaClayShade, (0..<12).map { .westAfrica(99 + Double($0) * 10.6, 112, 2.6, 8) })
            for step in 0..<4 {
                context.westAfricaBox(
                    step.isMultiple(of: 2) ? ink.westAfricaSand : ink.westAfricaSandShade, 151 - Double(step) * 1.2,
                    110.4 + Double(step) * 2.5, 20 + Double(step) * 2.4, 2.5)
            }
            for left in [145.0, 173] {
                context.westAfricaShape(
                    ink.westAfricaClayShade,
                    [(left, 121), (left + 0.6, 106), (left + 2.4, 101), (left + 4.4, 106), (left + 5, 121)])
                context.westAfricaShape(
                    ink.roof, [(left, 121), (left + 0.6, 106), (left + 2.4, 101), (left + 2.8, 121)])
            }
        }

        private static func minaret(_ place: GraphicsContext, _ ink: NativeCountryInk, _ size: Double) {
            var tower = place
            tower.scaleBy(x: size, y: size)
            tower.westAfricaShape(ink.roof, [(-13, 0), (-12, -58), (-8, -64), (8, -64), (12, -58), (13, 0)])
            tower.westAfricaShape(ink.westAfricaClayShade, [(6, 0), (6, -64), (8, -64), (12, -58), (13, 0)])
            for left in [-12.6, -4.6, 3.6] {
                tower.westAfricaShape(
                    ink.westAfricaClay,
                    [(left, 0), (left + 0.6, -60), (left + 2.2, -68), (left + 3.8, -60), (left + 4.6, 0)])
                tower.westAfricaShape(
                    ink.roof, [(left + 2.8, 0), (left + 2.8, -65), (left + 3.8, -60), (left + 4.6, 0)])
            }
            tower.westAfricaShape(ink.westAfricaClayShade, [(9, 0), (9.4, -60), (10.6, -68), (12, -60), (13, 0)])
            for row in 0..<4 {
                tower.westAfricaBoxes(
                    ink.westAfricaThatchShade,
                    (0..<5).map { .westAfrica(-11 + Double($0) * 5, -54 + Double(row) * 10, 2.8, 1.5) })
            }
            tower.westAfricaBoxes(
                ink.ground,
                [
                    .westAfrica(-6.6, -47, 2.2, 5), .westAfrica(1.4, -47, 2.2, 5), .westAfrica(-6.6, -27, 2.2, 5),
                    .westAfrica(1.4, -27, 2.2, 5),
                ])
            tower.westAfricaShape(
                ink.roof, [(-7, -62), (-5.6, -72), (-2.4, -78), (0, -87), (2.4, -78), (5.6, -72), (7, -62)])
            tower.westAfricaShape(
                ink.westAfricaClayShade, [(1.4, -62), (1.4, -76), (0, -87), (2.4, -78), (5.6, -72), (7, -62)])
            tower.westAfricaBoxes(
                ink.westAfricaThatchShade,
                [.westAfrica(-6.6, -70, 3, 1.3), .westAfrica(-0.4, -70, 3, 1.3), .westAfrica(4, -70, 3, 1.3)])
            tower.westAfricaOval(ink.pale, -1.7, -92, 3.4, 5.4)
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.mid, [(24, 135), (46, 126), (76, 121), (110, 119.6), (160, 120.4), (226, 118.6), (226, 136)])
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(82, 124, 16, 1), .westAfrica(134, 123.4, 20, 1), .westAfrica(176, 122.4, 18, 1),
                    .westAfrica(150, 127, 14, 1), .westAfrica(200, 125.4, 12, 1),
                ])
            context.westAfricaGrass(ink.leaf, [(186, 129.6, 9), (206, 130, 11), (216, 130, 8)])
            context.westAfricaGrass(ink.westAfricaForest, [(195, 130, 7), (212, 130, 6)])
            context.ground(ink)
        }

        static let pinasse: NativeCountryTravel = { context, ink, travel in
            let bob = sin(travel * 6 * .pi) * 0.5
            let boat = context.westAfricaLocal(3 + 47 * travel, 127.8 + bob)
            boat.westAfricaBoxes(
                ink.pale,
                [
                    .westAfrica(-2 - bob * 3, -0.6, 10, 1), .westAfrica(12, 0.4, 40, 1),
                    .westAfrica(54 + bob * 3, -0.6, 9, 1),
                ])
            boat.westAfricaCurve(
                ink.westAfricaThatchShade,
                [(12, -6), (13, -15), (18, -18.6), (32, -19.4), (44, -18), (48, -14), (48.6, -6)])
            boat.westAfricaCurve(
                ink.westAfricaThatch, [(12, -6), (13, -15), (18, -18.6), (32, -19.4), (36, -17), (36, -6)])
            for rib in 0..<4 {
                let left = 17 + Double(rib) * 7
                boat.westAfricaLine(ink.westAfricaThatchShade, 0.9, [(left, -7), (left - 0.4, -13), (left + 1, -18)])
            }
            boat.westAfricaBoxes(ink.ground, [.westAfrica(19, -12.6, 5, 4.6), .westAfrica(26, -12.6, 5, 4.6)])
            boat.westAfricaBox(ink.ridge, 38.6, -12.6, 5, 4.6)
            boat.westAfricaDots(ink.pale, [(52, -7, 2.4)])
            boat.westAfricaDots(ink.accent, [(49.4, -6.4, 2)])
            boat.westAfricaCurve(
                ink.deep,
                [
                    (-2, -11), (6, -7), (20, -6), (42, -6), (54, -7.4), (63, -13), (57, -3), (46, 0.6), (14, 0.6),
                    (4, -2.4),
                ])
            boat.westAfricaShape(
                ink.roof, [(3, -6.2), (20, -4.6), (42, -4.6), (57, -7), (55, -4.4), (42, -2.4), (18, -2.4), (6, -3.8)])
            for index in 0..<8 {
                let left = 9 + Double(index) * 5.4
                boat.westAfricaShape(
                    index.isMultiple(of: 2) ? ink.accent : ink.pale,
                    [(left, -3), (left + 1.7, -4.6), (left + 3.4, -3), (left + 1.7, -2)])
            }
            let pole = sin(travel * 5 * .pi) * 3
            boat.westAfricaLine(ink.westAfricaThatchShade, 1.1, [(6, -27), (3 - pole * 0.4, -12), (-2 - pole, 1)])
        }
    }
#endif
