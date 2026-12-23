#if os(iOS)
    import SwiftUI

    enum NativeMozambiqueScene {
        static let garden: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 84, y: 50), radius: 11, ink)
            for (left, top, width) in [(196.0, 60.0, 24.0), (92.0, 66.0, 16.0)] {
                context.fill(.box(left, top, width, 60), with: .color(ink.slope))
                context.windows(
                    CGRect(x: left + 2, y: top + 4, width: width - 4, height: 14), columns: 3, rows: 2, ink.haze)
            }
            context.easternAfricaCrown([(108, 72, 8), (118, 66, 10), (128, 72, 8)], ink)
            context.easternAfricaCrown([(178, 70, 8), (188, 65, 10), (198, 72, 8)], ink)
        }

        static let station: NativeCountryDrawing = { context, ink in
            wing(context, ink, 80, bays: 4)
            wing(context, ink, 174, bays: 4)
            dome(context, ink)
            pavilion(context, ink)
            entrance(context, ink)
        }

        private static func shade(_ ink: NativeCountryInk) -> Color { ink.leaf.mix(with: ink.deep, by: 0.45) }

        private static func wing(_ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, bays: Int) {
            let width = Double(bays) * 11 + 2, green = shade(ink)
            context.fill(.box(left, 78, width, 51), with: .color(ink.pale))
            context.fill(.box(left - 1.6, 74.6, width + 3, 3.6), with: .color(ink.stone))
            context.fill(.box(left, 78.2, width, 1.4), with: .color(ink.slope))
            for bay in 0..<bays {
                let start = left + 2 + Double(bay) * 11
                context.fill(.box(start, 82, 9, 18), with: .color(green))
                context.fill(.easternAfricaArch(start + 2.4, 85, 4.2, 15), with: .color(ink.deep))
                context.fill(.box(start - 0.4, 94.4, 9.8, 1.2), with: .color(ink.pale))
                for rail in 0..<4 {
                    context.fill(.box(start + 0.9 + Double(rail) * 2.2, 95.6, 0.9, 4.4), with: .color(ink.pale))
                }
                context.fill(.easternAfricaArch(start + 0.6, 106, 7.8, 21), with: .color(green))
                context.fill(.easternAfricaArch(start + 2.6, 110, 3.8, 17), with: .color(ink.deep))
            }
            context.fill(.box(left - 1, 100, width + 2, 2.4), with: .color(ink.stone))
            context.fill(.box(left - 1, 126.4, width + 2, 3), with: .color(ink.slope))
        }

        private static func dome(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let bronze = ink.roof.mix(with: ink.ridge, by: 0.55), dark = ink.roof.mix(with: ink.deep, by: 0.62)
            let shell = Path.easternAfricaCurve([
                (127, 44), (127, 36), (131, 28), (138, 22.4), (150, 20.6), (162, 22.4), (169, 28), (173, 36), (173, 44),
            ])
            context.easternAfricaShade(shell, bronze, from: 158, dark)
            for (foot, crown) in [(133.0, 141.0), (142.0, 146.0), (158.0, 154.0), (167.0, 159.0)] {
                context.easternAfricaLine(
                    [(foot, 40), (foot * 0.6 + crown * 0.4, 28), (crown, 21.6)], 1, ink.easternAfricaClay)
            }
            context.fill(.box(139, 19.4, 22, 2.6), with: .color(dark))
            context.fill(.polygon([(146, 19.4), (147.6, 16), (152.4, 16), (154, 19.4)]), with: .color(bronze))
            context.stroke(
                Path(ellipseIn: CGRect(x: 146.4, y: 9, width: 7.2, height: 7.2)), with: .color(dark), lineWidth: 1.2)
            context.stroke(
                Path(ellipseIn: CGRect(x: 148.8, y: 9, width: 2.4, height: 7.2)), with: .color(dark), lineWidth: 0.8)
        }

        private static func pavilion(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let green = shade(ink)
            context.easternAfricaShade(.box(125, 40, 50, 89), ink.pale, from: 164, ink.stone)
            context.fill(
                Path {
                    $0.move(to: CGPoint(x: 134, y: 42))
                    $0.addQuadCurve(to: CGPoint(x: 166, y: 42), control: CGPoint(x: 150, y: 26))
                    $0.addLine(to: CGPoint(x: 166, y: 58))
                    $0.addLine(to: CGPoint(x: 134, y: 58))
                }, with: .color(green))
            context.stroke(
                Path {
                    $0.move(to: CGPoint(x: 121.6, y: 41))
                    $0.addLine(to: CGPoint(x: 133, y: 41))
                    $0.addQuadCurve(to: CGPoint(x: 167, y: 41), control: CGPoint(x: 150, y: 25))
                    $0.addLine(to: CGPoint(x: 178.4, y: 41))
                }, with: .color(ink.haze), style: StrokeStyle(lineWidth: 3.2, lineJoin: .round))
            for left in [125.6, 166.2] {
                context.fill(.box(left, 43, 8.2, 15), with: .color(green))
                for column in [left + 0.6, left + 5] {
                    context.fill(.box(column, 43, 2.6, 15), with: .color(ink.pale))
                    context.fill(.box(column - 0.6, 43, 3.8, 1.8), with: .color(ink.haze))
                }
            }
            for side in [-1.0, 1.0] {
                context.fill(
                    .easternAfricaCurve([
                        (150 + side * 7, 56), (150 + side * 10, 50), (150 + side * 9, 43), (150 + side * 14, 49),
                        (150 + side * 14.4, 56),
                    ]), with: .color(ink.pale))
            }
            context.disc(CGPoint(x: 150, y: 47.6), 7.6, ink.pale)
            context.disc(CGPoint(x: 150, y: 47.6), 5.4, ink.deep)
            context.easternAfricaLine([(150, 44), (150, 47.6), (152.8, 49)], 0.9, ink.pale)
            context.fill(.box(122.4, 57.6, 55.2, 2), with: .color(ink.haze))
            context.fill(.box(125, 59.6, 50, 4.4), with: .color(green))
            context.fill(.box(123.4, 64, 53.2, 1.8), with: .color(ink.stone))
        }

        private static func entrance(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for level in stride(from: 70.0, through: 124, by: 6) {
                context.fill(.box(125, level, 9, 0.9), with: .color(ink.stone))
                context.fill(.box(166, level, 9, 0.9), with: .color(ink.slope))
            }
            context.fill(.easternAfricaArch(135, 68, 30, 58), with: .color(ink.stone))
            context.fill(.easternAfricaArch(137.4, 70.6, 25.2, 56), with: .color(ink.ridge))
            for left in [145.0, 154.2] { context.fill(.box(left, 71.4, 1.2, 24), with: .color(ink.pale)) }
            context.fill(.box(137.4, 82.6, 25.2, 1), with: .color(ink.pale))
            context.fill(.box(135, 93, 30, 1.8), with: .color(ink.pale))
            for rail in 0..<11 { context.fill(.box(136 + Double(rail) * 2.6, 94.8, 1.1, 5), with: .color(ink.pale)) }
            context.fill(.box(135, 99.4, 30, 3.4), with: .color(ink.pale))
            context.fill(.box(137.4, 102.8, 25.2, 24), with: .color(ink.deep))
            for left in [144.4, 153.4] {
                context.fill(.box(left, 102.8, 2.2, 23), with: .color(ink.easternAfricaClay))
            }
            context.fill(.box(147.6, 117, 1, 9), with: .color(ink.roof))
            for (inset, level) in [(0.0, 125.0), (-3.0, 127.0)] {
                context.fill(
                    .box(134 + inset, level, 32 - inset * 2, 2.2), with: .color(level > 126 ? ink.slope : ink.stone))
            }
        }

        static let square: NativeCountryDrawing = { context, ink in
            context.palm(57, base: 130, height: 37, lean: 3, ink)
            for left in [116.0, 186.0] {
                context.fill(.box(left - 0.7, 104, 1.4, 26), with: .color(ink.leaf.mix(with: ink.deep, by: 0.6)))
                context.fill(.box(left - 1.8, 125, 3.6, 5), with: .color(ink.leaf.mix(with: ink.deep, by: 0.6)))
                context.easternAfricaLine([(left - 4, 105), (left + 4, 105)], 1, ink.deep)
                for side in [-4.0, 0.0, 4.0] {
                    context.disc(CGPoint(x: left + side, y: side == 0 ? 101 : 103.4), 2, ink.haze)
                }
            }
            context.easternAfricaCrown([(200, 127, 3.4), (206, 125.4, 4.4), (213, 126.6, 4), (219, 125.4, 4)], ink)
            context.easternAfricaCrown([(74, 128, 3), (79, 126.6, 3.6), (84, 128, 3)], ink)
            context.ground(ink)
        }

        static func txopela(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let cab = context.easternAfricaPlaced(34 + 62 * travel, 129.2, scale: 1.04)
            cab.fill(.polygon([(2.4, -17), (19.6, -17), (24, -9), (24, -4), (2, -4)]), with: .color(ink.deep))
            cab.fill(.box(5, -11, 6.6, 6), with: .color(ink.easternAfricaClay))
            cab.fill(.box(3.6, -14, 2, 8), with: .color(ink.easternAfricaClay))
            cab.fill(.polygon([(18.6, -16.4), (20.4, -16.4), (24.8, -9), (22, -9)]), with: .color(ink.pale))
            cab.fill(
                .easternAfricaCurve([(-0.6, -17.6), (1, -21), (9, -22), (18, -21.4), (22, -17.6), (11, -17.2)]),
                with: .color(ink.leaf))
            cab.fill(.polygon([(-0.4, -18), (3, -18), (3, -3.6), (-0.2, -4)]), with: .color(ink.accent))
            cab.fill(.box(10.8, -17.6, 1.2, 12), with: .color(ink.accent))
            cab.fill(
                .polygon([
                    (-0.2, -8), (12, -8), (14, -5.6), (20.6, -5.6), (22, -10), (26, -9), (28.6, -4.4), (24, -3),
                    (0, -3),
                ]),
                with: .color(ink.accent))
            cab.fill(.polygon([(1, -6.4), (12.6, -6.4), (13.4, -5.2), (1, -5.2)]), with: .color(ink.pale))
            cab.disc(CGPoint(x: 26.4, y: -7.4), 1.4, ink.haze)
            for (center, radius) in [(5.6, 3.2), (24.4, 3.0)] {
                cab.disc(CGPoint(x: center, y: -radius), radius, ink.ridge)
                cab.disc(CGPoint(x: center, y: -radius), 1.5, ink.pale)
                let turn = travel * 21
                cab.easternAfricaLine(
                    [
                        (center - cos(turn) * 1.4, -radius - sin(turn) * 1.4),
                        (center + cos(turn) * 1.4, -radius + sin(turn) * 1.4),
                    ], 0.8, ink.deep)
            }
            cab.fill(.easternAfricaDome(24.6, base: -4, width: 8.6, height: 3), with: .color(ink.roof))
        }
    }
#endif
