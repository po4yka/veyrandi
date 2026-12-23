#if os(iOS)
    import SwiftUI

    enum NativeLithuaniaScene {
        static let donjon: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), brick = brush.brick.mix(with: ink.haze, by: 0.3)
            brush.fluff(70, 30, 30)
            brush.land(ink.slope, [(34, 111), (66, 101), (110, 97), (170, 98), (221, 95)])
            for (left, wide, columns) in [(124.0, 28.0, 4), (180, 26, 4)] {
                brush.block(brick, left, 58, wide, 36)
                brush.panes(
                    CGRect(x: left + 3, y: 64, width: wide - 7, height: 9), columns: columns, rows: 1, arched: true)
                brush.box(brush.lit(brick, 0.3), left, 76, wide, 1.2)
                brush.tiles(brush.dim(ink.roof, 0.26), CGRect(x: left, y: 42, width: wide, height: 16), inset: 5)
            }
            brush.block(brick, 151, 34, 30, 60)
            brush.box(brush.lit(brick, 0.3), 151, 52, 30, 1.2)
            brush.box(brush.lit(brick, 0.3), 151, 70, 30, 1.2)
            for (left, top) in [(155.0, 38.0), (163.4, 38), (171.8, 38), (155, 56), (163.4, 56), (171.8, 56)] {
                brush.arch(brush.shade(brick), left + 2.6, top + 11, 6, 11)
                brush.arch(ink.deep, left + 2.6, top + 10.4, 3.2, 8)
            }
            brush.shape(brush.dim(ink.roof, 0.26), [(147.6, 34), (158, 11), (174, 11), (184.4, 34)])
            brush.shape(brush.dim(ink.roof, 0.46), [(173, 34), (170, 11), (174, 11), (184.4, 34)])
            for top in [18.0, 25.6] {
                brush.line(brush.dim(ink.roof, 0.42), 0.7, [(157 - (top - 13) * 0.4, top), (171, top)])
            }
            for center in [158.0, 174] { brush.line(ink.deep, 0.9, [(center, 11.4), (center, 7)]) }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), brick = brush.brick
            for (center, wide, tall) in [(82.0, 15.0, 27.0), (92, 13, 21), (217, 14, 30)] {
                brush.tree(center, 110, wide, tall)
            }
            brush.box(brick, 104, 82, 100, 14)
            brush.box(ink.stone, 104, 94, 100, 16)
            for index in 0..<8 { brush.box(brick, 118 + Double(index) * 10, 79.4, 5.4, 3) }
            for (left, top, wide) in [
                (120.0, 98.0, 6.0), (130, 102, 5), (124, 106, 6), (168, 98, 5), (176, 103, 6), (166, 106, 5),
            ] { brush.box(brush.shade(ink.stone), left, top, wide, 1.3) }
            for left in [124.0, 134, 166, 176] { brush.box(ink.deep, left, 85.6, 1.6, 4.4) }
            round(brush, 107, 25, 56)
            round(brush, 198, 28, 60)
            brush.block(brick, 140, 70, 21, 40)
            brush.box(ink.stone, 140, 99, 13, 11)
            brush.arch(brush.lit(brick, 0.34), 150.4, 110, 12, 19)
            brush.arch(ink.deep, 150.4, 110, 8.4, 16)
            for left in [143.6, 149.4, 155.2] { brush.arch(ink.deep, left + 1, 82, 2.4, 6) }
            brush.tiles(brush.dim(ink.roof, 0.26), CGRect(x: 140, y: 56, width: 21, height: 14), inset: 6)
        }

        private static func round(
            _ brush: NativeEasternEuropeBrush, _ center: Double, _ width: Double, _ height: Double
        ) {
            let ink = brush.ink, brick = brush.brick, top = 110 - height
            brush.drum(ink.stone, (center, 111), width, 24, top: 0.97)
            brush.drum(brick, (center, 88), width * 0.94, height - 22)
            for (side, rise) in [(-0.28, 5.0), (0.06, 5.0), (-0.1, 12.0), (0.24, 12.0)] {
                brush.box(brush.shade(ink.stone), center + side * width, 110 - rise, width * 0.2, 1.3)
            }
            brush.band(brush.lit(brick, 0.34), (center, 86.6), width * 0.96, 1.8, sag: 0.8)
            brush.corbels(center, top + 7.6, width, count: 7)
            brush.drum(brick, (center, top + 8), width * 1.08, 8)
            for side in [-0.32, -0.06, 0.2] { brush.box(ink.deep, center + side * width, top + 2.4, 2, 3.6) }
            for side in [-0.22, 0.1] { brush.arch(ink.deep, center + side * width, top + 21, 2.4, 6) }
            brush.spire(brush.dim(ink.roof, 0.12), center, top + 0.6, width * 1.32, width * 0.92)
            brush.line(ink.deep, 0.9, [(center, top - width * 0.9), (center, top - width * 0.9 - 4)])
        }

        static let lake: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 110, from: 8, ink)
            brush.shape(
                ink.leaf,
                [(72, 111), (80, 108.4), (110, 109.4), (150, 109), (221, 108.4), (221, 115), (170, 116), (110, 115)])
            brush.shape(
                brush.dim(ink.leaf, 0.3),
                [(78, 112.4), (110, 115), (170, 116), (221, 115), (221, 117), (160, 118), (108, 117)])
            brush.shrub(112, 112, 13, 5)
            brush.shrub(168, 112, 15, 5.4)
            brush.ripples([(96, 121.4, 15), (128, 125.6, 13), (44, 115.6, 13)])
            bridge(brush)
            brush.reeds(198, 129, 9, 12)
            context.ground(ink)
        }

        private static func bridge(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wood = brush.dim(ink.roof, 0.42)
            for (left, top, tall) in [
                (154.0, 114.0, 8.0), (166, 116, 9), (180, 118, 10), (196, 120.6, 9), (212, 123, 7),
            ] {
                brush.box(brush.shade(wood), left, top, 2, tall)
            }
            brush.shape(wood, [(145, 109.6), (155.6, 109.6), (221, 119.6), (221, 126), (150, 113.6)])
            brush.shape(brush.lit(wood, 0.34), [(145, 109.6), (155.6, 109.6), (221, 119.6), (221, 122), (149, 111.8)])
            brush.line(wood, 1, [(155, 104.6), (221, 113.4)])
            brush.line(wood, 0.8, [(155, 107), (221, 116.4)])
            for index in 0..<8 {
                let left = 156 + Double(index) * 9
                brush.line(wood, 1.1, [(left, 104 + (left - 155) * 0.133), (left, 110 + (left - 155) * 0.152)])
            }
        }

        static func yacht(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = NativeEasternEuropeBrush(context, ink).moved(30 + 40 * travel, 126.6)
            place.wake(-11, -2, 12, travel * 20)
            let brush = place.turned(4 + sin(travel * 12) * 3, (13, 0))
            brush.line(ink.deep, 1.1, [(15, -4), (15, -40)])
            brush.shape(ink.accent, [(16.4, -38), (27.4, -6.4), (16.4, -7.4)])
            brush.shape(brush.lit(ink.accent, 0.4), [(16.4, -38), (20.4, -7), (16.4, -7.4)])
            brush.shape(ink.haze, [(14, -39), (14, -7.8), (0.6, -7.8), (6, -20)])
            brush.shape(ink.stone, [(14, -39), (14, -7.8), (9.4, -7.8)])
            for part in [0.4, 0.66] {
                brush.line(ink.mid, 0.7, [(14 - 14 * part, -39 + 31 * part), (14, -39 + 31 * part)])
            }
            brush.line(ink.deep, 1.1, [(0, -6.6), (15, -6.6)])
            brush.shape(ink.pale, [(5, -4), (8, -6), (15, -6), (18.6, -4)])
            brush.box(ink.deep, 9, -5.4, 5, 0.9)
            brush.blob(ink.deep, [(-3, -4.8), (6, -4.2), (18, -4.2), (31, -5.8), (24, -0.4), (12, 1.6), (0, 0.8)])
            brush.thread(ink.accent, 0.9, [(-0.4, -2.6), (10, -2.2), (20, -2.4), (25, -3.2)])
            place.shape(ink.pale, [(21, 1.2), (25, -1.6 + sin(travel * 20) * 0.7), (29, 1.2)])
        }
    }
#endif
