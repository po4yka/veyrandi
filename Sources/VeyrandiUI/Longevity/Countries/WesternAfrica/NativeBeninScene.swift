#if os(iOS)
    import SwiftUI

    enum NativeBeninScene {
        static let lake: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 112, y: 44), radius: 17, ink)
            for (left, width, top) in [(62.0, 16.0, 92.0), (84.0, 20.0, 88.0), (202.0, 24.0, 82.0)] {
                context.westAfricaBox(ink.slope, left, top, width, 13)
                context.westAfricaShape(
                    ink.slope,
                    [
                        (left - 3, top), (left + width * 0.3, top - 11), (left + width * 0.7, top - 11),
                        (left + width + 3, top),
                    ])
                for post in 0..<4 {
                    context.westAfricaBox(ink.slope, left + 1 + Double(post) * (width - 3) / 3, top + 12, 1.1, 14)
                }
            }
            context.water(top: 110, from: 34, ink)
        }

        static let village: NativeCountryDrawing = { context, ink in
            house(context, ink, CGRect(x: 178, y: 72, width: 40, height: 26), roof: 30)
            house(context, ink, CGRect(x: 118, y: 74, width: 44, height: 26), roof: 38)
            context.westAfricaBox(ink.deep, 158, 99, 24, 1.8)
            context.westAfricaBox(ink.deep, 164, 100, 1.4, 22)
            context.westAfricaBox(ink.deep, 175, 100, 1.4, 22)
            context.westAfricaLine(ink.deep, 1.2, [(112, 122), (117, 99)])
            context.westAfricaLine(ink.deep, 1.2, [(106, 122), (111, 99)])
            for step in 0..<4 {
                context.westAfricaBox(ink.deep, 107.4 + Double(step) * 1.2, 117 - Double(step) * 5, 5.6, 1)
            }
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, roof: Double
        ) {
            let left = frame.minX, width = frame.width, top = frame.minY, base = frame.maxY
            for post in 0..<5 {
                context.westAfricaBox(ink.deep, left + 1 + Double(post) * (width - 4) / 4, base, 1.8, 124 - base)
            }
            context.wall(frame, ink)
            for slat in 1..<Int(width / 4) {
                context.westAfricaBox(ink.slope, left + Double(slat) * 4, top, 0.8, frame.height)
            }
            context.westAfricaBox(ink.deep, left + width * 0.36, base - 17, 8, 17)
            context.westAfricaBox(ink.deep, left + width * 0.7, base - 16, 6, 6)
            context.westAfricaBox(ink.ridge, left - 7, base, width + 11, 2.4)
            context.westAfricaCurve(
                ink.westAfricaThatch,
                [
                    (left - 7, top + 5), (left + 4, top - roof * 0.4), (left + width * 0.3, top - roof),
                    (left + width * 0.7, top - roof), (left + width - 4, top - roof * 0.4), (left + width + 7, top + 5),
                    (left + width * 0.5, top + 3.4),
                ])
            context.westAfricaCurve(
                ink.westAfricaThatchShade,
                [
                    (left + width * 0.62, top + 4), (left + width * 0.6, top - roof * 0.5),
                    (left + width * 0.66, top - roof), (left + width * 0.72, top - roof + 1),
                    (left + width - 4, top - roof * 0.4), (left + width + 7, top + 5),
                ])
            context.westAfricaBox(ink.westAfricaThatchShade, left + width * 0.26, top - roof - 1.6, width * 0.48, 3)
        }

        static let shallows: NativeCountryDrawing = { context, ink in
            for (left, height) in [
                (186.0, 13.0), (190.0, 16.0), (194.0, 12.0), (198.0, 17.0), (202.0, 13.0), (206.0, 15.0), (210.0, 12.0),
            ] {
                context.westAfricaLine(ink.deep, 1, [(left, 129), (left + 1.6, 129 - height)])
            }
            for (left, top, width) in [(152.0, 124.0, 16.0), (120.0, 126.0, 12.0)] {
                context.westAfricaOval(ink.leaf, left, top, width, 4)
            }
            context.ground(ink)
        }

        static func pirogue(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(38 + 26 * travel, 127)
            local.westAfricaLine(ink.deep, 1.2, [(20, -4), (20, -38)])
            local.westAfricaLine(ink.deep, 1, [(8, -36), (34, -39)])
            local.westAfricaCurve(
                ink.pale, [(9, -36), (20, -37.4), (33, -38.6), (36, -24), (33, -9), (20, -9.4), (9, -9), (11, -22)])
            local.westAfricaShape(ink.accent, [(20.6, -37.4), (33, -38.4), (35.4, -27), (20.6, -26)])
            local.westAfricaShape(ink.roof, [(9.6, -23), (20.6, -23), (20.6, -9.6), (9.4, -9.4)])
            local.westAfricaCurve(
                ink.deep, [(-4, -8), (4, -4.6), (20, -4), (36, -4.6), (46, -8.6), (40, -1), (30, 1), (10, 1), (2, -1)])
        }
    }
#endif
