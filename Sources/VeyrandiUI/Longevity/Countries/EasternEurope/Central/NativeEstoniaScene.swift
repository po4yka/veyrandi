#if os(iOS)
    import SwiftUI

    enum NativeEstoniaScene {
        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.fluff(96, 24, 28)
            brush.block(ink.pale, 148, 64, 50, 46)
            brush.tiles(ink.ridge, CGRect(x: 148, y: 46, width: 50, height: 18), inset: 4)
            for index in 0..<5 {
                let center = 162 + Double(index) * 8
                brush.arch(ink.deep, center, 86, 3.4, 17)
                brush.box(ink.stone, center + 3.2, 66, 1.6, 20)
            }
            brush.block(ink.pale, 133, 48, 19, 62)
            for center in [138.0, 143.4] {
                brush.arch(ink.stone, center, 72, 4.6, 19)
                brush.arch(ink.deep, center, 71, 2.6, 16)
            }
            brush.box(ink.stone, 131.6, 46.8, 21.8, 1.8)
            let copper = brush.dim(ink.leaf, 0.2)
            for center in [134.4, 150.6] { brush.cone(copper, center, 47, 4.6, 14) }
            brush.cone(copper, 142.5, 47, 17, 40)
            brush.line(brush.lit(copper, 0.24), 0.8, [(138, 45), (142, 12)])
            brush.oval(ink.accent, 141.2, 4.6, 2.6, 2.6)
            dome(brush)
            for frame in [
                CGRect(x: 92, y: 82, width: 20, height: 22), CGRect(x: 112, y: 76, width: 20, height: 28),
                CGRect(x: 152, y: 80, width: 21, height: 24), CGRect(x: 172, y: 76, width: 22, height: 28),
            ] { brush.house(frame, roof: 12, columns: 3, rows: 2, frame.minX == 112 ? brush.sand : nil) }
        }

        private static func dome(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.block(ink.pale, 204, 52, 14, 56)
            brush.arch(ink.deep, 209, 68, 3.4, 10)
            brush.box(ink.stone, 202.6, 50.8, 16.8, 1.8)
            brush.context.dome(211, base: 50.8, width: 15, height: 9, ink.ridge)
            brush.block(ink.pale, 208.8, 37, 4.4, 5.4)
            brush.cone(ink.ridge, 211, 37.4, 7, 15)
        }

        static let walls: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.lit(brush.sand, 0.3)
            brush.box(stone, 86, 95, 135, 22)
            brush.box(ink.deep, 86, 93, 135, 3)
            for index in 0..<24 { brush.box(brush.shade(ink.roof), 86 + Double(index) * 5.8, 92.6, 1.2, 3.6) }
            brush.tiles(ink.roof, CGRect(x: 86, y: 87, width: 137, height: 6), inset: 1)
            for index in 0..<13 {
                let center = 92 + Double(index) * 10.4
                brush.arch(brush.dim(stone, 0.2), center, 117, 7.4, 15)
                brush.arch(brush.dim(stone, 0.34), center + 0.9, 117, 5.2, 13)
            }
            tower(brush, (84, 118), 20, 40)
            tower(brush, (122, 118), 22, 48)
            tower(brush, (164, 118), 21, 42)
            tower(brush, (203, 118), 24, 52)
        }

        private static func tower(
            _ brush: NativeEasternEuropeBrush, _ foot: (Double, Double), _ width: Double, _ height: Double
        ) {
            let ink = brush.ink, stone = brush.lit(brush.sand, 0.3), top = foot.1 - height
            brush.drum(stone, (foot.0, foot.1), width, height, top: 0.94)
            for (side, rise) in [(-0.34, 8.0), (0.02, 13.0), (-0.24, 22.0), (0.1, 27.0)] where rise < height - 12 {
                brush.box(brush.dim(stone, 0.22), foot.0 + side * width, foot.1 - rise, width * 0.2, 1.1)
            }
            brush.box(ink.deep, foot.0 - width * 0.22, top + 16, 1.9, 5)
            brush.box(ink.deep, foot.0 + width * 0.1, top + 24, 1.9, 5)
            brush.corbels(foot.0, top + 8, width * 1.04, count: 7)
            brush.drum(stone, (foot.0, top + 8.4), width * 1.1, 9)
            for side in [-0.36, -0.1, 0.16] { brush.box(ink.deep, foot.0 + side * width, top + 2, 2, 3.4) }
            brush.spire(ink.roof, foot.0, top, width * 1.3, width * 1.16)
            for part in [0.34, 0.62] {
                let half = width * 0.65 * part
                brush.line(
                    brush.dim(ink.roof, 0.24), 0.7,
                    [
                        (foot.0 - half, top - width * 1.16 * (1 - part)),
                        (foot.0 + half, top - width * 1.16 * (1 - part)),
                    ])
            }
            brush.line(ink.deep, 0.9, [(foot.0, top - width * 1.14), (foot.0, top - width * 1.14 - 3.4)])
        }

        static let harbor: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.lit(ink.leaf, 0.12), [(52, 121), (70, 116.6), (110, 115), (160, 115.4), (221, 114.4)])
            for (center, wide, tall) in [
                (68.0, 14.0, 22.0), (103, 15, 23), (112, 11, 16), (143, 14, 22), (184, 15, 24), (218, 13, 20),
            ] { brush.tree(center, 118.6, wide, tall) }
            brush.shrub(124, 119, 14, 6)
            brush.shrub(192, 119, 15, 7)
            brush.box(ink.stone, 48, 118.4, 173, 1.4)
            brush.box(ink.ridge, 50, 119.8, 171, 2.4)
            context.water(top: 121, from: 8, ink)
            brush.ripples([(106, 124, 15), (146, 126, 16), (188, 124, 17)])
            context.ground(ink)
        }

        static func cog(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = NativeEasternEuropeBrush(context, ink).moved(22 + 44 * travel, 126.6)
            place.wake(-10, -1.6, 11, travel * 20)
            let brush = place.turned(sin(travel * 12) * 1.8, (18, 0)), wood = brush.dim(ink.roof, 0.4)
            brush.line(ink.deep, 0.8, [(4, -10), (19, -37)])
            brush.line(ink.deep, 0.8, [(34, -9), (19, -37)])
            brush.line(ink.deep, 1.5, [(19, -6), (19, -39)])
            brush.shape(wood, [(16.4, -40.6), (21.6, -40.6), (20.8, -37), (17.2, -37)])
            let puff = 2.4 + sin(travel * 9) * 0.8
            brush.blob(
                ink.pale,
                [
                    (7, -36), (19, -35), (31, -36), (32 + puff, -24), (30, -11.6), (19, -10 + puff * 0.3), (8, -11.6),
                    (9 + puff, -24),
                ])
            for start in [12.4, 20.8] {
                let curve = (0...8).map { step -> (Double, Double) in
                    let part = Double(step) / 8
                    return (start + puff * sin(.pi * part), -35.2 + 24 * part)
                }
                brush.shape(ink.accent, curve + curve.reversed().map { ($0.0 + 4.4, $0.1) })
            }
            brush.line(ink.deep, 1.1, [(6, -35.8), (32, -35.8)])
            brush.block(wood, -1, -13.4, 9, 6)
            brush.merlons(wood, -1, -13.2, 9, count: 3)
            brush.shape(wood, [(-3, -8.6), (3, -7), (30, -7), (41, -11.4), (36, -1), (28, 1.6), (6, 1.6), (0, -1)])
            brush.line(brush.shade(wood), 0.9, [(-1.6, -5), (6, -4), (30, -4), (38, -6)])
            brush.line(brush.lit(wood, 0.3), 0.8, [(-0.6, -2.6), (6, -1.4), (28, -1.4), (36.6, -3)])
            brush.shape(ink.deep, [(-3.4, -7), (-1, -7), (0.6, 1), (-2, 1)])
            place.shape(ink.pale, [(30, 1.6), (34.6, -1.2 + sin(travel * 20) * 0.6), (38.6, 1.6)])
        }
    }
#endif
