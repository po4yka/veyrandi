#if os(iOS)
    import SwiftUI

    enum NativeEquatorialGuineaScene {
        static let peak: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope,
                [(44, 140), (70, 108), (98, 78), (124, 56), (140, 50), (160, 56), (190, 76), (222, 92), (240, 140)])
            context.westAfricaCurve(
                ink.mid, [(140, 50), (160, 56), (190, 76), (222, 92), (240, 140), (150, 140), (146, 100), (138, 74)])
            context.cloud(70, 84, width: 44, ink)
            context.cloud(196, 60, width: 32, ink)
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.westAfricaClayShade, [(138, 78), (161, 40), (184, 78)])
            context.wall(CGRect(x: 118, y: 80, width: 88, height: 34), ink)
            for center in [124.0, 200.0] {
                lancet(context, ink.deep, CGRect(x: center - 2.6, y: 86, width: 5.2, height: 16))
            }
            context.westAfricaShape(ink.pale, [(143, 114), (143, 66), (161, 46), (179, 66), (179, 114)])
            for left in [130.0, 176.0] { tower(context, ink, left) }
            context.disc(CGPoint(x: 161, y: 72), 7, ink.ridge)
            context.disc(CGPoint(x: 161, y: 72), 5.2, ink.accent)
            for spoke in 0..<4 {
                let angle = Double(spoke) * .pi / 4
                context.westAfricaLine(
                    ink.ridge, 0.8,
                    [(161 - 5 * cos(angle), 72 - 5 * sin(angle)), (161 + 5 * cos(angle), 72 + 5 * sin(angle))])
            }
            context.westAfricaBox(ink.stone, 146, 83, 30, 1.8)
            lancet(context, ink.stone, CGRect(x: 153, y: 87, width: 16, height: 27))
            lancet(context, ink.deep, CGRect(x: 155.4, y: 91, width: 11.2, height: 23))
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double) {
            let middle = left + 8
            context.wall(CGRect(x: left, y: 50, width: 16, height: 64), ink)
            context.westAfricaShape(ink.westAfricaClay, [(left + 1, 50), (middle, 12), (left + 15, 50)])
            context.westAfricaShape(ink.westAfricaClayShade, [(middle, 12), (left + 15, 50), (middle + 2, 50)])
            for corner in [left - 0.6, left + 13.2] {
                context.westAfricaShape(ink.pale, [(corner, 50), (corner + 1.7, 39), (corner + 3.4, 50)])
            }
            context.westAfricaBox(ink.mid, left - 1, 49.4, 18, 1.8)
            context.westAfricaBox(ink.mid, left - 1, 74, 18, 1.6)
            for shift in [3.0, 9.0] {
                lancet(context, ink.deep, CGRect(x: left + shift, y: 54, width: 4, height: 16))
            }
            lancet(context, ink.deep, CGRect(x: left + 5, y: 79, width: 6, height: 13))
            lancet(context, ink.deep, CGRect(x: left + 4, y: 98, width: 8, height: 16))
        }

        private static func lancet(_ context: GraphicsContext, _ color: Color, _ frame: CGRect) {
            let rise = frame.width * 0.9
            var shape = Path()
            shape.move(to: CGPoint(x: frame.minX, y: frame.maxY))
            shape.addLine(to: CGPoint(x: frame.minX, y: frame.minY + rise))
            shape.addQuadCurve(
                to: CGPoint(x: frame.midX, y: frame.minY), control: CGPoint(x: frame.minX, y: frame.minY + rise * 0.35))
            shape.addQuadCurve(
                to: CGPoint(x: frame.maxX, y: frame.minY + rise),
                control: CGPoint(x: frame.maxX, y: frame.minY + rise * 0.35))
            shape.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY))
            context.fill(shape, with: .color(color))
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.palm(108, base: 113, height: 40, lean: -5, ink)
            context.palm(213, base: 113, height: 46, lean: 3, ink)
            context.palm(96, base: 113, height: 28, lean: -3, ink)
            for left in [110.0, 206.0] { context.westAfricaOval(ink.leaf, left, 103, 14, 12) }
            context.westAfricaShape(ink.ridge, [(74, 119), (84, 112), (220, 112), (220, 119)])
            context.westAfricaBox(ink.stone, 83, 111.4, 137, 1.8)
            context.water(top: 117, from: 32, ink)
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 44 + 78 * travel, y: 127))
        }
    }
#endif
