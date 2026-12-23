#if os(iOS)
    import SwiftUI

    enum NativeNigeriaScene {
        static let rock: NativeCountryDrawing = { context, ink in
            let shape = Path.westAfricaCurve([
                (92, 122), (99, 98), (104, 74), (109, 52), (117, 38), (130, 30), (144, 17), (164, 11), (184, 14),
                (197, 25), (203, 48), (206, 80), (212, 122),
            ])
            context.fill(shape, with: .color(ink.mid))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaCurve(
                ink.ridge, [(176, 10), (182, 40), (178, 70), (190, 100), (188, 130), (236, 130), (236, 10)])
            for (left, top, low) in [
                (109.0, 44.0, 84.0), (117.0, 32.0, 104.0), (127.0, 22.0, 72.0), (135.0, 20.0, 112.0),
                (146.0, 14.0, 66.0),
                (153.0, 12.0, 96.0), (164.0, 12.0, 78.0), (171.0, 13.0, 108.0),
            ] {
                streak(clipped, ink.slope, CGRect(x: left, y: top, width: 2 + (low - top) * 0.03, height: low - top))
            }
            for frame in [
                CGRect(x: 187, y: 22, width: 3.4, height: 58), CGRect(x: 196, y: 34, width: 3, height: 66),
                CGRect(x: 204, y: 54, width: 2.6, height: 48),
            ] {
                streak(clipped, ink.mid, frame)
            }
        }

        private static func streak(_ context: GraphicsContext, _ color: Color, _ frame: CGRect) {
            context.westAfricaShape(
                color,
                [
                    (frame.minX, frame.minY), (frame.maxX, frame.minY), (frame.maxX + 1.4, frame.midY),
                    (frame.maxX - 0.8, frame.maxY), (frame.minX + 0.8, frame.maxY), (frame.minX - 1, frame.midY),
                ])
        }

        static let bush: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(46, 140), (76, 112), (110, 103), (160, 105), (200, 101), (236, 100), (236, 142)])
            for (left, top, width) in [
                (74.0, 98.0, 20.0), (88.0, 91.0, 24.0), (108.0, 96.0, 20.0), (170.0, 92.0, 22.0), (202.0, 86.0, 26.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, width * 0.86)
            }
            for (left, top, width) in [(130.0, 100.0, 24.0), (160.0, 103.0, 22.0), (188.0, 98.0, 25.0)] {
                let frame = CGRect(x: left, y: top, width: width, height: 118 - top)
                context.wall(frame, ink)
                context.hip(frame, height: 6.6, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 8), columns: 3, rows: 1, ink.deep)
            }
            for (left, width) in [(118.0, 14.0), (152.0, 12.0), (182.0, 10.0), (210.0, 16.0)] {
                context.westAfricaOval(ink.leaf, left, 119 - width * 0.8, width, width)
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.ridge, [(18, 132), (34, 117), (220, 117), (220, 132)])
            for dash in 0..<8 { context.westAfricaBox(ink.pale, 40 + Double(dash) * 23, 122.4, 11, 1.2) }
            context.ground(ink)
        }

        static func danfo(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(36 + 68 * travel, 128 + 0.4 * sin(travel * 20 * .pi))
            local.westAfricaCurve(
                ink.accent,
                [
                    (0, -4), (0, -14), (1.4, -19.6), (12, -20.4), (28, -20.2), (34, -17.6), (38, -10.6), (40, -8),
                    (40, -3.6), (20, -2.8),
                ])
            local.westAfricaBox(ink.deep, 0, -9.4, 39, 1.4)
            local.westAfricaBox(ink.deep, 0, -6.8, 40, 1.4)
            for left in [2.4, 10.4, 18.4] { local.westAfricaBox(ink.deep, left, -17.6, 6.4, 6) }
            local.westAfricaShape(ink.deep, [(26.6, -17.6), (32, -17.4), (35.6, -11.6), (26.6, -11.6)])
            local.westAfricaBox(ink.pale, 38, -7.8, 2.2, 2.2)
            for wheel in [8.0, 32.0] {
                local.disc(CGPoint(x: wheel, y: -3), 3.4, ink.deep)
                local.disc(CGPoint(x: wheel, y: -3), 1.4, ink.stone)
            }
        }
    }
#endif
