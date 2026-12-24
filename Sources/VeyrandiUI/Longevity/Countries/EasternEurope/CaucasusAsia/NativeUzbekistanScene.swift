#if os(iOS)
    import SwiftUI

    enum NativeUzbekistanScene {
        private static func tile(_ ink: NativeCountryInk) -> Color { ink.mid.mix(with: ink.leaf, by: 0.3) }

        static let domes: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 66, y: 42), radius: 10, ink)
            brush.land(ink.haze, [(30, 131), (56, 112), (90, 106), (140, 104), (221, 102)])
            for center in [116.0, 186] { dome(brush, center) }
        }

        private static func dome(_ brush: NativeEasternEuropeBrush, _ center: Double) {
            let ink = brush.ink, blue = brush.lit(tile(ink), 0.16), brick = brush.sand
            brush.drum(brick, (center, 82), 24, 26)
            brush.band(tile(ink), (center, 58), 24, 2.6, sag: 0.8)
            for index in 0..<6 {
                let left = center - 10.4 + Double(index) * 3.9
                brush.shape(tile(ink), [(left, 67), (left + 1.4, 64), (left + 2.8, 67), (left + 1.4, 70)])
            }
            func rib(_ part: Double) -> [(Double, Double)] {
                (0...10).map { step in
                    let rise = Double(step) / 10
                    let wide =
                        13.6 * (rise < 0.24 ? 0.94 + 0.06 * rise / 0.24 : pow(cos((rise - 0.24) / 0.76 * .pi / 2), 0.7))
                    return (center + part * wide, 57 - 26 * rise)
                }
            }
            let parts = [-1.0, -0.8, -0.52, -0.18, 0.18, 0.52, 0.8, 1]
            for index in 0..<7 {
                let tint = index < 2 ? brush.lit(blue, 0.24) : index < 4 ? blue : brush.shade(blue)
                brush.shape(
                    index % 2 == 0 ? tint : brush.dim(tint, 0.16), rib(parts[index]) + rib(parts[index + 1]).reversed())
            }
            brush.box(ink.pale, center - 12.6, 56, 25.2, 1.6)
            brush.line(ink.accent, 1, [(center, 32), (center, 26)])
            brush.oval(ink.accent, center - 1.2, 27.6, 2.4, 2.4)
        }

        static let madrasah: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), brick = brush.lit(brush.sand, 0.16), blue = tile(ink)
            for (left, wide) in [(94.0, 32.0), (176, 34)] {
                brush.box(brick, left, 76, wide, 44)
                brush.box(blue, left, 76, wide, 2.6)
                brush.box(ink.pale, left, 79.4, wide, 0.9)
                for index in 0..<3 {
                    let center = left + 6 + Double(index) * 10
                    for base in [97.0, 118] {
                        brush.box(brush.dim(brick, 0.12), center - 4.2, base - 16.4, 8.4, 16.4)
                        brush.pointed(blue, center, base, 7, 15)
                        brush.pointed(brush.dim(blue, 0.56), center, base, 5, 12.4)
                    }
                }
            }
            for center in [92.0, 210] { minaret(brush, center) }
            portal(brush, brick, blue)
        }

        private static func portal(_ brush: NativeEasternEuropeBrush, _ brick: Color, _ blue: Color) {
            let ink = brush.ink
            brush.block(brick, 124, 44, 54, 76)
            brush.box(blue, 127, 47, 48, 73)
            brush.box(brick, 130.6, 50.6, 40.8, 70)
            brush.box(ink.pale, 129, 49, 44, 1)
            for index in 0..<8 {
                let left = 131.4 + Double(index) * 5
                brush.shape(ink.pale, [(left, 53.4), (left + 1.7, 51.8), (left + 3.4, 53.4), (left + 1.7, 55)])
            }
            for index in 0..<8 {
                let top = 60 + Double(index) * 7
                for left in [127.8, 172.4] {
                    brush.shape(ink.pale, [(left, top), (left + 1, top - 2), (left + 2, top), (left + 1, top + 2)])
                }
            }
            brush.box(blue, 132.6, 57, 36.8, 24)
            for side in [-1.0, 1] {
                brush.oval(ink.accent, 151 + side * 13 - 3, 60, 6, 6)
                brush.shape(
                    ink.accent,
                    [
                        (151 + side * 16.4, 70.6), (151 + side * 14, 67.6), (151 + side * 9, 68),
                        (151 + side * 6.4, 65.6),
                        (151 + side * 8, 70), (151 + side * 13, 71.4),
                    ])
            }
            brush.pointed(ink.pale, 151, 120, 31, 57)
            brush.pointed(brick, 151, 120, 28.4, 54.4)
            brush.pointed(brush.dim(blue, 0.4), 151, 120, 25, 50)
            for (center, base) in [(144.4, 96.0), (157.6, 96)] {
                brush.pointed(brush.lit(blue, 0.2), center, base, 7, 12)
                brush.pointed(ink.deep, center, base, 4.4, 9)
            }
            brush.box(brush.lit(blue, 0.2), 139, 97.6, 24, 1.2)
            brush.pointed(brush.lit(blue, 0.2), 151, 120, 12, 19)
            brush.pointed(ink.deep, 151, 120, 9, 16)
        }

        private static func minaret(_ brush: NativeEasternEuropeBrush, _ center: Double) {
            let ink = brush.ink, brick = brush.sand, blue = tile(ink)
            brush.drum(brick, (center, 121), 13, 82, top: 0.72)
            for row in 0..<8 {
                let top = 48 + Double(row) * 9, wide = 9.6 + (top - 39) * 0.042
                brush.band(blue, (center, top), wide, 1.6, sag: 0.6)
                for side in [-2.6, 0.8] {
                    brush.shape(
                        blue,
                        [
                            (center + side, top + 5), (center + side + 1.2, top + 2.8), (center + side + 2.4, top + 5),
                            (center + side + 1.2, top + 7.2),
                        ])
                }
            }
            brush.shape(
                brush.dim(brick, 0.1), [(center - 4.8, 40), (center - 7.4, 33), (center + 7.4, 33), (center + 4.8, 40)])
            for index in 0..<5 {
                brush.box(brush.dim(brick, 0.4), center - 5.4 + Double(index) * 2.4, 34.4, 1.1, 3)
            }
            brush.box(blue, center - 8, 30.6, 16, 2.8)
            brush.box(ink.pale, center - 8, 30, 16, 1)
        }

        static let terrace: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (index, top) in [117.4, 119.6].enumerated() {
                let left = 78 - Double(index) * 4
                brush.box(brush.lit(brush.sand, 0.5), left, top, 221 - left, 1.3)
                brush.box(brush.dim(brush.sand, 0.26), left, top + 1.3, 221 - left, 1)
            }
            brush.shape(brush.lit(brush.sand, 0.2), [(18, 130), (38, 121.8), (221, 121.8), (221, 130)])
            for left in stride(from: 48.0, to: 221, by: 14) {
                brush.shape(
                    brush.dim(brush.sand, 0.14),
                    [(left, 125.6), (left + 4, 123.8), (left + 8, 125.6), (left + 4, 127.4)])
            }
            for (left, base, wide) in [(104.0, 121.0, 11.0), (184, 121, 12)] {
                brush.shrub(left, base, wide, wide * 0.42)
            }
            context.ground(ink)
        }

        static func arba(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(16 + 34 * travel, 128.6),
                wood = brush.dim(ink.roof, 0.34)
            donkey(brush.moved(27, 0, scale: 0.8), travel * 23)
            brush.line(wood, 1.4, [(2, -12), (24, -11.4), (46, -11.6)])
            brush.shape(wood, [(0, -13.4), (24, -13.4), (24, -11), (0, -11)])
            for (index, spot) in [
                (3.0, -17.4), (8.4, -18), (13.8, -17.6), (18.4, -17), (6, -21.6), (11.4, -22), (16, -21),
            ].enumerated() {
                brush.oval([ink.accent, brush.lit(ink.leaf, 0.2)][index % 2], spot.0 - 0.4, spot.1, 5.6, 5)
            }
            for post in [0.6, 23] { brush.line(wood, 1.2, [(post, -11), (post, -18)]) }
            brush.line(brush.lit(wood, 0.3), 1, [(0, -15), (24, -15)])
            brush.wheel(11.6, 0, radius: 9.6, spokes: 5, turn: travel * 5.2)
        }

        private static func donkey(_ brush: NativeEasternEuropeBrush, _ phase: Double) {
            let ink = brush.ink, coat = ink.stone.mix(with: ink.ridge, by: 0.3)
            brush.horse(coat, ink.ridge, phase: phase, reach: 2.8)
            for (left, tint) in [(18.4, brush.shade(coat)), (20.6, coat)] {
                brush.shape(tint, [(left, -26), (left - 1.4, -33.6), (left + 1, -34), (left + 2.6, -26.6)])
            }
            brush.oval(ink.pale, 25.4, -22.4, 3.4, 3.4)
            brush.shape(ink.roof, [(5, -17.8), (13.6, -17.8), (13.8, -11.4), (4.8, -11.4)])
            brush.line(ink.pale, 0.9, [(5, -13), (13.6, -13)])
        }
    }
#endif
