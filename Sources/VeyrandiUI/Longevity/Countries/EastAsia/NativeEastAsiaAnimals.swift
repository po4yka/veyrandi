#if os(iOS)
    import SwiftUI

    enum NativeEastAsiaAnimals {
        static func ox(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ swing: Double) {
            let across = foot.x, down = foot.y - 11, shade = ink.stone.mix(with: ink.mid, by: 0.35)
            for (shift, side, color) in [
                (-6.0, 1.0, shade), (5.0, -1.0, shade), (-8.0, -1.0, ink.stone), (7.0, 1.0, ink.stone),
            ] {
                context.eastAsiaLine(
                    color, [(across + shift, down + 2), (across + shift + side * swing, foot.y - 1)], width: 2)
            }
            context.eastAsiaLine(shade, [(across - 10.4, down - 2), (across - 12, down + 5)], width: 1)
            context.eastAsiaFill(
                ink.stone,
                .polygon([
                    (across - 11, down - 3), (across - 8, down - 5), (across + 2, down - 4.4), (across + 5, down - 7.6),
                    (across + 9, down - 5),
                    (across + 11, down), (across + 8, down + 4), (across - 9, down + 4), (across - 11, down + 1),
                ]),
                .polygon([
                    (across + 7, down - 6), (across + 13, down - 8.4), (across + 16, down - 7.6),
                    (across + 19, down - 2.6), (across + 17, down - 1.4),
                    (across + 12, down - 2.4), (across + 9, down + 2),
                ]))
            context.eastAsiaLine(
                ink.deep, [(across + 13.6, down - 8.4), (across + 15.4, down - 11.4), (across + 14.4, down - 14)],
                width: 1.2)
            context.disc(CGPoint(x: across + 15, y: down - 5.6), 0.8, ink.deep)
        }

        static func wheel(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: CGPoint, _ radius: Double,
            _ turn: Double
        ) {
            let ring = CGRect(
                x: center.x - radius + 0.8, y: center.y - radius + 0.8, width: radius * 2 - 1.6,
                height: radius * 2 - 1.6)
            context.stroke(Path(ellipseIn: ring), with: .color(ink.deep), lineWidth: 1.6)
            for spoke in 0..<4 {
                let angle = turn + Double(spoke) * .pi / 4, reach = radius - 1
                context.eastAsiaLine(
                    ink.deep,
                    [
                        (center.x - reach * cos(angle), center.y - reach * sin(angle)),
                        (center.x + reach * cos(angle), center.y + reach * sin(angle)),
                    ], width: 0.9)
            }
            context.disc(center, radius * 0.26, ink.accent)
        }

        static func elephant(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ swing: Double
        ) {
            let across = foot.x, down = foot.y - 14, skin = ink.slope, shade = ink.mid
            let legs = [(-6.0, 1.0, shade), (6.0, -1.0, shade), (-10.0, -1.0, skin), (9.0, 1.0, skin)]
            for (shift, side, color) in legs {
                context.eastAsiaLine(
                    color, [(across + shift, down + 3), (across + shift + side * swing, foot.y - 2.4)], width: 4.8)
            }
            context.eastAsiaLine(shade, [(across - 14, down - 4), (across - 17, down + 5)], width: 1.2)
            context.eastAsiaFill(
                skin, .eastAsiaOval(across - 1, down - 2, 30, 18), .eastAsiaOval(across + 15, down - 6, 15, 14))
            context.eastAsiaLine(
                skin,
                [
                    (across + 20, down - 4), (across + 23, down + 3), (across + 22.6, down + 9),
                    (across + 25.6, down + 11),
                ], width: 3.4)
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (across + 17.4, down + 0.6), (across + 20, down - 0.4), (across + 26, down + 2.4),
                    (across + 27, down + 1), (across + 25.6, down + 4),
                ]))
            context.eastAsiaFill(
                shade,
                .polygon([
                    (across + 7, down - 11), (across + 13, down - 9.4), (across + 14, down - 3),
                    (across + 9.4, down + 3.4), (across + 5, down - 2),
                ]))
            context.disc(CGPoint(x: across + 17.8, y: down - 6.4), 0.9, ink.deep)
        }
    }
#endif
