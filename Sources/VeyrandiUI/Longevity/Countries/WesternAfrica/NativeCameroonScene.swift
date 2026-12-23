#if os(iOS)
    import SwiftUI

    enum NativeCameroonScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope, [(48, 140), (86, 104), (118, 92), (160, 88), (204, 90), (236, 92), (236, 142)])
            plug(context, ink, (104, 60, 11))
            plug(context, ink, (206, 40, 14))
            plug(context, ink, (160, 9, 21))
        }

        private static func plug(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ place: (Double, Double, Double)
        ) {
            let (center, top, half) = place, tall = 112 - top
            let shape = Path.polygon([
                (center - half * 1.7, 112), (center - half * 1.1, top + tall * 0.72),
                (center - half * 0.9, top + tall * 0.42), (center - half * 0.62, top + tall * 0.2),
                (center - half * 0.5, top + tall * 0.07), (center - half * 0.1, top),
                (center + half * 0.34, top + tall * 0.03),
                (center + half * 0.56, top + tall * 0.14), (center + half * 0.72, top + tall * 0.34),
                (center + half * 1.06, top + tall * 0.62), (center + half * 1.8, 112),
            ])
            context.fill(shape, with: .color(ink.stone))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaShape(
                ink.mid,
                [
                    (center + half * 0.1, top - 2), (center + half * 0.02, top + tall * 0.24),
                    (center + half * 0.28, top + tall * 0.5), (center + half * 0.1, top + tall * 0.76),
                    (center + half * 0.5, 114), (center + half * 2, 114), (center + half * 2, top - 2),
                ])
            for (shift, start, end) in [
                (-0.44, 0.24, 0.62), (-0.18, 0.12, 0.5), (-0.62, 0.56, 0.9), (-0.22, 0.6, 0.94),
            ] {
                clipped.westAfricaShape(
                    ink.pale,
                    [
                        (center + half * shift, top + tall * start),
                        (center + half * (shift + 0.16), top + tall * (start + 0.03)),
                        (center + half * (shift - 0.02), top + tall * end),
                        (center + half * (shift - 0.2), top + tall * end),
                    ])
            }
            for (shift, start, end) in [(0.42, 0.18, 0.5), (0.7, 0.5, 0.86)] {
                clipped.westAfricaShape(
                    ink.ridge,
                    [
                        (center + half * shift, top + tall * start),
                        (center + half * (shift + 0.18), top + tall * (start + 0.05)),
                        (center + half * (shift + 0.36), top + tall * end),
                        (center + half * (shift + 0.1), top + tall * end),
                    ])
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.ridge, [(74, 140), (110, 114), (150, 104), (190, 101), (236, 98), (236, 142)])
            for (left, base, width) in [(196.0, 112.0, 22.0), (164.0, 114.0, 20.0)] {
                hut(context, ink, (left, base, width))
            }
            for (left, base, width) in [(182.0, 129.0, 28.0), (136.0, 129.0, 26.0)] {
                hut(context, ink, (left, base, width))
            }
        }

        private static func hut(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ place: (Double, Double, Double)
        ) {
            let (left, base, width) = place, wall = width * 0.46, top = base - wall
            context.wall(CGRect(x: left, y: top, width: width, height: wall), ink)
            for (across, down) in [(0.08, 0.3), (0.3, 0.62), (0.12, 0.78), (0.74, 0.36), (0.84, 0.7)] {
                context.westAfricaBox(ink.mid, left + width * across, top + wall * down, 2.6, 1.3)
            }
            context.westAfricaBox(ink.deep, left + width * 0.42, base - wall * 0.74, width * 0.22, wall * 0.74)
            let middle = left + width / 2, apex = top - width * 0.72
            context.westAfricaCurve(
                ink.westAfricaThatch,
                [
                    (left - 4, top + 2), (left + width * 0.2, top - width * 0.3), (middle, apex),
                    (left + width * 0.8, top - width * 0.3), (left + width + 4, top + 2), (middle, top + 3),
                ])
            context.westAfricaShape(
                ink.westAfricaThatchShade,
                [
                    (middle, apex), (left + width * 0.8, top - width * 0.3), (left + width + 3.6, top + 2),
                    (middle + 2, top + 3),
                ])
            context.westAfricaBox(ink.westAfricaThatchShade, middle - 1, apex - 4, 2, 5)
        }

        static let field: NativeCountryDrawing = { context, ink in
            for (center, height) in [(170.0, 17.0), (174.5, 20.0), (214.0, 22.0), (218.0, 18.0)] {
                context.westAfricaLine(ink.leaf, 1.2, [(center, 129), (center, 129 - height)])
                context.westAfricaOval(ink.roof, center - 1.3, 125 - height, 2.6, 7)
                context.westAfricaLine(ink.leaf, 1.2, [(center, 122), (center + 4, 118 - height * 0.1)])
                context.westAfricaLine(ink.leaf, 1.2, [(center, 119), (center - 4, 115 - height * 0.1)])
            }
            context.ground(ink)
        }

        static func zebu(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            animal(context.westAfricaLocal(9 + 42 * travel, 129, scale: 0.66), ink, travel)
            animal(context.westAfricaLocal(42 + 46 * travel, 129), ink, travel + 0.04)
        }

        private static func animal(_ local: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            local.westAfricaLegs(
                ink.westAfricaClayShade, [(6, -11, 2.4), (24, -11, 0.6)], width: 2.8, reach: 2, travel)
            local.westAfricaLegs(ink.roof, [(3, -12, 0.4), (27, -12, 2.8)], width: 3, reach: 2, travel)
            local.westAfricaCurve(
                ink.roof,
                [
                    (0, -18), (3, -21), (13, -20.4), (19, -21), (22.6, -26.6), (26.4, -24), (29, -21.4), (33.4, -24.6),
                    (37, -24), (42.6, -17.4), (40.6, -15), (35.4, -17), (31, -12), (27, -8.6), (16, -8.4), (4, -9.6),
                ])
            local.westAfricaLine(ink.pale, 1.7, [(35, -24), (31.4, -28), (31, -34), (34, -39)])
            local.westAfricaLine(ink.stone, 1.7, [(36, -24), (39.4, -28), (41.6, -33), (41, -38)])
            local.westAfricaShape(ink.westAfricaClayShade, [(33.4, -23), (28.6, -22), (32.6, -20)])
            local.disc(CGPoint(x: 37, y: -20.6), 0.8, ink.deep)
            local.westAfricaLine(ink.roof, 1.1, [(0.4, -18), (-1.6, -12), (-1, -6)])
        }
    }
#endif
