#if os(iOS)
    import SwiftUI

    enum NativeGambiaScene {
        static let savanna: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 146, y: 58), radius: 25, ink)
            context.westAfricaCurve(ink.slope, [(52, 140), (88, 108), (130, 100), (176, 98), (236, 96), (236, 142)])
            context.westAfricaFanPalm(110, base: 106, height: 48, ink)
            context.westAfricaFanPalm(182, base: 104, height: 70, ink)
            context.westAfricaFanPalm(206, base: 106, height: 86, ink)
            for (left, top, width) in [
                (118.0, 94.0, 14.0), (128.0, 91.0, 17.0), (192.0, 92.0, 16.0), (212.0, 88.0, 18.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, width)
            }
        }

        static let circle: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.stone, [(40, 140), (76, 118), (120, 107), (170, 104), (236, 106), (236, 142)])
            for (left, top, width) in [
                (100.0, 93.0, 8.0), (118.0, 89.0, 9.0), (138.0, 87.0, 9.0), (159.0, 87.0, 9.0), (180.0, 88.0, 9.0),
                (201.0, 91.0, 9.0),
            ] {
                pillar(
                    context, (ink.westAfricaClayShade, ink.westAfricaClayShade),
                    CGRect(x: left, y: top, width: width, height: 113 - top))
            }
        }

        private static func pillar(_ context: GraphicsContext, _ colors: (Color, Color), _ frame: CGRect) {
            let left = frame.minX, width = frame.width, top = frame.minY, base = frame.maxY
            let shape = Path.polygon([
                (left - width * 0.08, base + 3), (left + width * 0.03, top + 3), (left + width * 0.16, top + 0.4),
                (left + width * 0.5, top - 0.6), (left + width * 0.86, top + 0.4), (left + width * 0.97, top + 3),
                (left + width * 1.08, base + 3),
            ])
            context.fill(shape, with: .color(colors.0))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaShape(
                colors.1,
                [
                    (left + width * 0.66, top - 2), (left + width * 0.58, top + frame.height * 0.4),
                    (left + width * 0.7, base + 5), (left + width * 1.3, base + 5), (left + width * 1.3, top - 2),
                ])
        }

        static let front: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (82.0, 105.0, 13.0), (106.0, 98.0, 15.0), (134.0, 93.0, 17.0), (165.0, 95.0, 17.0), (196.0, 90.0, 18.0),
            ] {
                pillar(
                    context, (ink.roof, ink.westAfricaClayShade),
                    CGRect(x: left, y: top, width: width, height: 130 - top))
                for (across, down) in [(0.24, 0.3), (0.44, 0.52), (0.2, 0.72)] {
                    context.westAfricaOval(
                        ink.westAfricaClay, left + width * across, top + (130 - top) * down, 2.6, 1.6)
                }
            }
            for left in [78.0, 101.0, 127.0, 157.0, 188.0] {
                for blade in 0..<3 {
                    let shift = Double(blade) * 2 - 2
                    context.westAfricaShape(
                        ink.leaf, [(left - 1 + shift, 130), (left + shift * 1.8, 121), (left + 1 + shift, 130)])
                }
            }
            context.ground(ink)
        }

        static func beeEaters(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(38.0, 74.0), (52.0, 58.0), (62.0, 80.0)].enumerated() {
                let local = context.westAfricaLocal(start.0 + 26 * travel, start.1 - 32 * travel, scale: 1.1)
                let flap = 0.3 + 0.7 * sin(travel * 30 * .pi + 1.1 + Double(index) * 0.7)
                local.westAfricaShape(ink.westAfricaClayShade, [(-1, 0), (-4, -11 * flap), (5, -1)])
                local.westAfricaLine(ink.accent, 0.9, [(-5, 0.6), (-16, 2.6)])
                local.westAfricaShape(ink.accent, [(-4, -1), (-11, 0.2), (-10.6, 2.8), (-4, 1.8)])
                local.westAfricaCurve(ink.accent, [(-6, 0.6), (0, -2.4), (6, -2.8), (7, 0), (1, 2.6)])
                local.westAfricaCurve(ink.leaf, [(5, -2.8), (8.4, -3.4), (10, -1.6), (8, 0.4), (5, 0.8)])
                local.westAfricaLine(ink.deep, 1, [(9.6, -1.8), (14, -0.8)])
                local.westAfricaShape(ink.roof, [(-3, 0), (-8, -13 * flap), (3, -1)])
            }
        }
    }
#endif
