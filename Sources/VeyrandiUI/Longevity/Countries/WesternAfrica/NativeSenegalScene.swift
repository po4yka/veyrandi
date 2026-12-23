#if os(iOS)
    import SwiftUI

    enum NativeSenegalScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.palm(120, base: 100, height: 54, lean: -5, ink)
            context.palm(168, base: 100, height: 74, lean: 4, ink)
            context.westAfricaShape(ink.slope, [(70, 113), (80, 102), (220, 102), (220, 113)])
            house(context, ink, CGRect(x: 88, y: 68, width: 28, height: 36), paint: ink.haze)
            house(context, ink, CGRect(x: 178, y: 46, width: 40, height: 58), paint: ink.westAfricaClay)
            house(context, ink, CGRect(x: 124, y: 58, width: 40, height: 46), paint: ink.pale)
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, paint: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            context.fill(Path(frame), with: .color(paint))
            context.westAfricaBox(ink.stone, left + width * 0.8, top, width * 0.2, frame.height)
            context.hip(frame, height: 9, ink.roof)
            let columns = Int(width / 8)
            for floor in 0..<Int(frame.height / 18) {
                let row = top + 4 + Double(floor) * 18
                context.windows(
                    CGRect(x: left + 1, y: row - 1.6, width: width - 2, height: 14), columns: columns, rows: 1, ink.leaf
                )
                context.windows(
                    CGRect(x: left + 1.9, y: row, width: width - 4, height: 12), columns: columns, rows: 1, ink.deep)
                context.westAfricaBox(ink.westAfricaThatchShade, left - 2, row + 10.4, width + 4, 1.6)
                context.westAfricaBox(ink.westAfricaThatchShade, left - 2, row + 6, width + 4, 1)
                for post in 0...Int(width / 4) {
                    context.westAfricaBox(
                        ink.westAfricaThatchShade, left - 2 + Double(post) * (width + 3) / Double(Int(width / 4)),
                        row + 6, 0.9, 5)
                }
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.water(top: 110, from: 30, ink)
            context.westAfricaShape(ink.stone, [(34, 122), (42, 99), (58, 99), (58, 122)])
            for center in [106.0, 158.0, 210.0] {
                context.westAfricaShape(
                    ink.stone, [(center - 4, 98), (center + 4, 98), (center + 5.4, 126), (center - 5.4, 126)])
                context.westAfricaShape(
                    ink.slope, [(center + 1, 98), (center + 4, 98), (center + 5.4, 126), (center + 1.4, 126)])
            }
            for start in [54.0, 106.0, 158.0, 210.0] { truss(context, ink, start) }
            context.westAfricaBox(ink.ridge, 42, 95.4, 178, 4)
            context.westAfricaBox(ink.pale, 42, 94.6, 178, 1.2)
        }

        private static func truss(_ context: GraphicsContext, _ ink: NativeCountryInk, _ start: Double) {
            func rise(_ part: Double) -> (Double, Double) { (start + part * 52, 95 - 6 - 88 * part * (1 - part)) }
            context.westAfricaLine(ink.ridge, 2.6, (0...8).map { rise(Double($0) / 8) })
            for index in 0...8 {
                let part = Double(index) / 8, high = rise(part)
                context.westAfricaLine(ink.ridge, 1.3, [high, (high.0, 96)])
                guard index < 8 else { continue }
                let next = rise(part + 0.125)
                context.westAfricaLine(ink.ridge, 0.8, [high, (next.0, 96)])
                context.westAfricaLine(ink.ridge, 0.8, [(high.0, 96), next])
            }
        }

        static let quay: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.deep,
                [(166, 113), (174, 120), (192, 122), (210, 119), (219, 112), (213, 126), (196, 129), (176, 127)])
            context.westAfricaShape(
                ink.roof, [(173.4, 121), (192, 123.4), (212, 120.6), (210.4, 123.6), (192, 126), (175.4, 123.8)])
            context.ground(ink)
        }

        static func pelicans(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(40.0, 70.0), (58.0, 56.0)].enumerated() {
                let local = context.westAfricaLocal(start.0 + 30 * travel, start.1 - 24 * travel, scale: 1.1)
                let flap = 0.45 + 0.55 * sin(travel * 20 * .pi + 1 + Double(index) * 0.7)
                local.westAfricaCurve(ink.mid, [(-1, -1), (0, -7 * flap), (-5, -15 * flap), (5, -9 * flap), (7, -1)])
                local.westAfricaShape(ink.stone, [(-8, -1), (-14, -1.6), (-13, 1.6), (-7, 1.4)])
                local.westAfricaCurve(
                    ink.haze,
                    [(-10, 0), (-3, -3), (6, -3), (10, -5), (13, -6.4), (15.4, -4.4), (13, -1.6), (7, 2), (-3, 3)])
                local.westAfricaCurve(
                    ink.accent, [(14.4, -5.4), (20, -3.6), (26, -1.8), (21, 0.6), (15.6, 0), (14, -2.4)])
                local.disc(CGPoint(x: 13.4, y: -4.6), 0.7, ink.deep)
                local.westAfricaCurve(
                    ink.haze, [(-6, -1), (-4, -8 * flap), (-10, -15 * flap), (1, -10 * flap), (4, -1), (0, 0.6)])
                local.westAfricaCurve(
                    ink.ridge, [(-6.6, -11 * flap), (-13, -18 * flap), (-10, -15 * flap), (-3, -11 * flap)])
            }
        }
    }
#endif
