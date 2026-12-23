#if os(iOS)
    import SwiftUI

    enum NativeUkraineScene {
        private static func rail(_ place: Double) -> Double { 128 - 0.42 * (place - 18) }

        static let bank: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.fluff(80, 34, 28)
            brush.land(ink.haze, [(20, 131), (48, 114), (84, 104), (130, 100), (221, 96)])
            brush.land(
                ink.leaf.mix(with: ink.haze, by: 0.4),
                [(40, 131), (70, 106), (100, 88), (130, 76), (170, 72), (221, 70)])
            for (center, base, tall) in [
                (119.0, 84.0, 24.0), (130, 80, 26), (212, 78, 28), (220, 80, 22),
            ] {
                brush.tree(center, base, tall * 0.66, tall, ink.leaf.mix(with: ink.haze, by: 0.24))
            }
        }

        private static func teal(_ ink: NativeCountryInk) -> Color {
            ink.mid.mix(with: ink.leaf, by: 0.42).mix(with: ink.pale, by: 0.3)
        }

        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), wall = teal(ink)
            brush.block(ink.stone, 134, 84, 74, 20)
            brush.box(ink.pale, 132.6, 82.4, 76.8, 2.2)
            for center in [142.0, 152, 190, 200] { brush.arch(ink.ridge, center, 102, 5, 11) }
            for center in [157.0, 185] { turret(brush, (center, 54), 0.8) }
            dome(brush, wall)
            brush.block(wall, 146, 54, 50, 30)
            brush.block(wall, 158, 50, 26, 34)
            for left in [146.0, 153, 158, 163.4, 176.4, 181.6, 186.6, 193.4] {
                brush.box(ink.pale, left, 55, 2.2, 28)
                brush.box(ink.accent, left - 0.4, 55, 3, 1.4)
            }
            brush.box(ink.pale, 145, 52.4, 52, 2.2)
            brush.box(ink.pale, 145, 81.4, 52, 1.6)
            brush.blob(ink.pale, [(155, 53), (162, 49), (171, 41), (180, 49), (187, 53), (171, 53)])
            brush.blob(wall, [(161, 52), (166, 48.6), (171, 44), (176, 48.6), (181, 52), (171, 52.4)])
            brush.oval(ink.accent, 169.4, 46.6, 3.2, 3.2)
            brush.arch(ink.pale, 171, 83, 9, 18)
            brush.arch(ink.deep, 171, 83, 6, 15.4)
            brush.oval(ink.pale, 168.4, 57.4, 5.2, 5.2)
            brush.oval(ink.deep, 169.4, 58.4, 3.2, 3.2)
            for center in [150.6, 191.2] {
                brush.arch(ink.pale, center, 78, 5, 14)
                brush.arch(ink.deep, center, 78, 3, 12)
                brush.oval(ink.deep, center - 1.4, 58, 2.8, 2.8)
            }
            for center in [146.0, 196] { turret(brush, (center, 56), 1) }
        }

        private static func turret(_ brush: NativeEasternEuropeBrush, _ spot: (Double, Double), _ scale: Double) {
            let ink = brush.ink, place = brush.moved(spot.0, spot.1, scale: scale)
            place.block(teal(ink), -4.4, -16, 8.8, 44)
            for side in [-5.4, 3.2] { place.box(ink.pale, side, -15, 2.2, 43) }
            place.arch(ink.deep, 0, -3, 2.8, 9)
            for top in [-16.6, -1.2] { place.box(ink.pale, -6.2, top, 12.4, 1.6) }
            place.context.dome(0, base: -16.6, width: 10.6, height: 6.6, ink.leaf)
            place.box(ink.pale, -2, -26.4, 4, 4.4)
            place.onion(ink.accent, 0, -26, 5.4, 6)
            place.line(ink.accent, 0.9, [(0, -31), (0, -34.4)])
        }

        private static func dome(_ brush: NativeEasternEuropeBrush, _ wall: Color) {
            let ink = brush.ink, green = brush.dim(ink.leaf, 0.06)
            brush.block(wall, 158, 38, 26, 16)
            for left in [157.4, 163.4, 176.6, 182.4] { brush.box(ink.pale, left, 38, 2, 15) }
            for center in [167.0, 171, 175] { brush.arch(ink.deep, center, 51, 2.6, 10) }
            brush.box(ink.pale, 156, 36.6, 30, 2)
            func shell(_ part: Double) -> [(Double, Double)] {
                (0...8).map { step in
                    let rise = Double(step) / 8
                    return (171 + part * 14 * pow(cos(rise * .pi / 2), 0.7), 36.8 - 17 * rise)
                }
            }
            brush.shape(green, shell(-1) + shell(1).reversed())
            brush.shape(brush.lit(green, 0.24), shell(-0.86) + shell(-0.5).reversed())
            brush.shape(brush.shade(green), shell(0.44) + shell(1).reversed())
            for part in [-0.46, 0, 0.46] { brush.line(ink.accent, 0.9, shell(part)) }
            brush.box(ink.pale, 168, 14.4, 6, 6)
            brush.box(ink.deep, 170.2, 15.6, 1.6, 3.8)
            brush.box(ink.accent, 167.2, 13.6, 7.6, 1.2)
            brush.onion(ink.accent, 171, 13.8, 6, 6)
            brush.line(ink.accent, 0.9, [(171, 8.4), (171, 5)])
        }

        static let hill: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.sand
            brush.land(
                brush.dim(ink.leaf, 0.22), [(28, 131), (66, 118), (104, 104), (132, 100), (170, 101), (221, 98)])
            for row in 0..<9 {
                let top = 101 + Double(row) * 3, half = 7 + Double(row) * 0.9
                brush.box(brush.lit(stone, 0.5), 171 - half, top, half * 2, 1.5)
                brush.box(brush.dim(stone, 0.26), 171 - half, top + 1.5, half * 2, 1.5)
            }
            for (center, base, tall) in [
                (128.0, 108.0, 24.0), (140, 114, 20), (150, 122, 22), (192, 116, 22), (204, 112, 27), (216, 118, 24),
                (134, 128, 22), (199, 128, 19), (118, 128, 17),
            ] { brush.tree(center, base, tall * 0.7, tall) }
            for (left, base) in [(104.0, 129.0), (148, 129), (184, 129), (208, 129)] { brush.shrub(left, base, 14, 6) }
            for place in stride(from: 34.0, through: 112, by: 13) {
                brush.line(brush.dim(stone, 0.4), 1.4, [(place, rail(place)), (place, 131)])
                brush.line(brush.dim(stone, 0.4), 0.8, [(place, rail(place) + 2), (place + 13, 131)])
            }
            brush.shape(stone, [(14, rail(14) + 0.6), (124, rail(124) + 0.6), (124, rail(124) + 3.4), (14, 131)])
            brush.line(ink.deep, 1, [(16, rail(16)), (124, rail(124))])
            brush.block(ink.pale, 112, 76, 18, 13)
            brush.shape(ink.roof, [(110, 77), (114, 71), (128, 71), (132, 77)])
            brush.arch(ink.deep, 118, 88, 8, 9)
            context.ground(ink)
        }

        static func funicular(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 22 + 50 * travel, brush = NativeEasternEuropeBrush(context, ink)
            func slant(_ color: Color, _ start: Double, _ end: Double, _ low: Double, _ high: Double) {
                brush.shape(
                    color,
                    [
                        (left + start, rail(left + start) - high), (left + end, rail(left + end) - high),
                        (left + end, rail(left + end) - low), (left + start, rail(left + start) - low),
                    ])
            }
            brush.line(ink.deep, 0.8, [(left + 32, rail(left + 32) - 2), (118, rail(118) - 2)])
            slant(ink.deep, 1, 31, 1.4, 3.4)
            slant(ink.accent, 0, 32, 3, 10)
            slant(ink.pale, 0, 32, 9.4, 19)
            slant(brush.shade(ink.accent), 0, 32, 3, 4.4)
            slant(ink.ridge, -1, 33, 18.6, 20.6)
            slant(ink.pale, 6, 26, 20.4, 21.6)
            for start in [1.6, 12.4, 23.2] {
                slant(ink.deep, start, start + 3.4, 11, 17)
                slant(ink.deep, start + 4.2, start + 7.4, 11, 17)
            }
            for start in [9.6, 20.4] {
                slant(brush.shade(ink.accent), start, start + 2, 4, 17.4)
                slant(ink.deep, start + 0.4, start + 1.6, 11, 16.4)
            }
            slant(ink.pale, 0.6, 31.4, 7, 7.9)
            for center in [4.0, 9, 23, 28] {
                let place = left + center
                brush.moved(place, rail(place) - 1.6).turned(travel * 900, (0, 0)).box(ink.pale, -0.5, -1.5, 1, 3)
                brush.context.stroke(
                    Path(ellipseIn: CGRect(x: place - 1.7, y: rail(place) - 3.3, width: 3.4, height: 3.4)),
                    with: .color(ink.deep), lineWidth: 1)
            }
        }
    }
#endif
