#if os(iOS)
    import SwiftUI

    enum NativeEastAsiaAnimals {
        static func step(_ distance: Double, _ offset: Double, stride: Double) -> CGPoint {
            let count = distance / stride + offset, share = count - count.rounded(.down)
            guard share > 0.6 else { return CGPoint(x: stride * (0.3 - share), y: 0) }
            let swing = (share - 0.6) / 0.4
            return CGPoint(x: stride * (0.6 * swing - 0.3), y: sin(swing * .pi))
        }

        static func leg(
            _ context: inout GraphicsContext, _ color: Color, hip: CGPoint, foot: CGPoint, build: CGSize
        ) {
            let knee = CGPoint(x: (hip.x + foot.x) / 2 + build.height, y: (hip.y + foot.y) / 2)
            var limb = Path()
            limb.move(to: hip)
            limb.addLine(to: knee)
            limb.addLine(to: foot)
            context.stroke(
                limb, with: .color(color), style: StrokeStyle(lineWidth: build.width, lineCap: .round, lineJoin: .round)
            )
        }

        static func ox(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ distance: Double, far: Bool
        ) {
            var local = context
            local.translateBy(x: foot.x, y: foot.y)
            let coat = far ? ink.eastAsiaDusk : ink.haze, shade = far ? ink.mid : ink.stone
            for (shift, offset, color) in [(-7.0, 0.5, shade), (7.0, 0.0, shade), (-9.0, 0.0, coat), (8.6, 0.5, coat)] {
                let step = step(distance, offset, stride: 11)
                leg(
                    &local, color, hip: CGPoint(x: shift, y: -9),
                    foot: CGPoint(x: shift + step.x, y: -1 - step.y * 1.8),
                    build: CGSize(width: 2, height: shift < 0 ? -0.8 : 0.7))
            }
            local.eastAsiaLine(shade, [(-12, -14), (-13.6, -7)], width: 0.9)
            local.eastAsiaFill(ink.deep, .eastAsiaOval(-13.7, -6, 1.8, 3))
            local.eastAsiaFill(
                coat,
                .eastAsiaSoft([
                    (-12.4, -9), (-13, -14.6), (-8, -17), (1, -16), (5.6, -20.6), (9, -17.4), (13, -13), (11, -8),
                    (4, -6.6), (-7, -6.6),
                ]),
                .eastAsiaSoft([
                    (7, -17), (13, -19.6), (17, -20.4), (20.4, -18), (23.4, -11.6), (21, -10), (17, -12.4), (13, -9),
                    (8, -8),
                ]))
            local.eastAsiaFill(shade, .eastAsiaSoft([(-11, -8), (4, -9.4), (12, -9.6), (5, -6), (-7, -6)]))
            local.eastAsiaLine(ink.deep, [(17, -19.4), (19.2, -22.6), (18, -26)], width: 1.1)
            local.eastAsiaLine(ink.deep, [(15.6, -19.4), (16, -22.6), (14, -25.4)], width: 1.1)
            local.eastAsiaFill(shade, .eastAsiaOval(14, -17.6, 4, 1.8))
            local.disc(CGPoint(x: 18.4, y: -16.4), 0.7, ink.deep)
            local.disc(CGPoint(x: 21.8, y: -11.6), 0.9, ink.deep)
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
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ distance: Double
        ) {
            var local = context
            local.translateBy(x: foot.x, y: foot.y)
            let skin = ink.slope, shade = ink.mid
            for (shift, offset, color) in [
                (-7.0, 0.5, shade), (6.0, 0.75, shade), (-11.0, 0.0, skin), (8.4, 0.25, skin),
            ] {
                let step = step(distance, offset, stride: 12)
                leg(
                    &local, color, hip: CGPoint(x: shift, y: -11),
                    foot: CGPoint(x: shift + step.x, y: -2.4 - step.y * 1.8),
                    build: CGSize(width: 4.8, height: 0.4))
            }
            local.eastAsiaLine(shade, [(-15, -19), (-17.4, -10)], width: 1.1)
            local.eastAsiaFill(ink.deep, .eastAsiaOval(-17.5, -8.6, 1.8, 3))
            local.eastAsiaFill(
                skin,
                .eastAsiaSoft([
                    (-15.6, -9), (-17, -17), (-12, -24), (-2, -27), (8, -24.6), (12.6, -18), (11, -9), (2, -7),
                    (-9, -7),
                ]),
                .eastAsiaSoft([
                    (8, -24), (10.6, -30), (14.6, -28.4), (18.4, -28.6), (21.6, -23), (21.4, -15), (17, -10.6),
                    (10, -13),
                ]))
            elephantFace(&local, ink)
        }

        private static func elephantFace(_ local: inout GraphicsContext, _ ink: NativeCountryInk) {
            local.eastAsiaLine(ink.slope, [(19.4, -19), (21.6, -12.4)], width: 4.4)
            local.eastAsiaLine(ink.slope, [(21.6, -12.4), (22, -5.6), (25.4, -3.4)], width: 3)
            local.eastAsiaLine(ink.mid, [(20.6, -10.6), (22.8, -10.8)], width: 0.8)
            local.eastAsiaLine(ink.mid, [(20.7, -7.8), (22.9, -7.8)], width: 0.8)
            local.eastAsiaFill(
                ink.pale, .eastAsiaSoft([(17, -13.6), (19, -14.4), (22, -10.4), (26.6, -11.4), (21.6, -7.6)]))
            local.eastAsiaFill(
                ink.mid, .eastAsiaSoft([(7, -25), (13.6, -23.6), (14.6, -16), (11, -8.6), (7.4, -14)]))
            local.disc(CGPoint(x: 17.4, y: -21), 0.9, ink.deep)
            local.eastAsiaFill(
                ink.roof, .polygon([(-10.6, -23.4), (-3, -25.4), (3.6, -24.8), (5, -12.4), (-11.4, -12.4)]))
            local.eastAsiaFill(ink.accent, .polygon([(-11.2, -14.6), (4.8, -14.6), (5, -12.4), (-11.4, -12.4)]))
            local.eastAsiaFill(ink.pale, .polygon([(-10.9, -17), (4.5, -17), (4.6, -15.8), (-11, -15.8)]))
            for bead in 0..<4 { local.disc(CGPoint(x: -8.4 + Double(bead) * 3.6, y: -20), 0.8, ink.accent) }
        }
    }
#endif
