#if os(iOS)
    import SwiftUI

    enum NativeBulgariaScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(NativeEasternEuropePeak(apex: (122, 30), left: 56, right: 190, base: 130, snow: 0.2))
            brush.peak(NativeEasternEuropePeak(apex: (166, 14), left: 92, right: 250, base: 130, snow: 0.24))
            brush.land(brush.dim(ink.leaf, 0.3), [(48, 130), (70, 100), (100, 74), (140, 62), (180, 58), (221, 52)])
            for (center, base, tall) in [
                (57.0, 129.6, 22.0), (66, 128, 28), (72, 104, 18), (86, 92, 20), (100, 82, 19), (116, 76, 22),
                (134, 72, 20), (150, 70, 23),
                (184, 66, 20), (200, 64, 24), (214, 62, 20),
            ] { brush.fir(center, base, tall * 0.56, tall, brush.dim(ink.leaf, 0.1)) }
        }

        static let cloister: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.pale, 64, 72, 158, 58)
            for (row, top) in [72.0, 86, 100].enumerated() {
                brush.box(brush.dim(ink.stone, 0.1), 66, top + 1.4, 155, 11)
                for index in 0..<16 {
                    let center = 71 + Double(index) * 10
                    brush.arch(ink.pale, center, top + 12.6, 9.6, 11.4)
                    brush.arch(ink.ridge, center, top + 12.6, 6.8, 9.8)
                    brush.box(ink.pale, center + 3.9, top + 4, 2.2, 9)
                    if row > 0 { brush.box(brush.shade(ink.roof), center - 3.6, top + 9.4, 7.2, 0.9) }
                }
                brush.box(ink.roof, 63, top + 12.6, 159, 1.4)
            }
            for center in [84.0, 144, 204] { brush.block(ink.pale, center, 56, 3.6, 8) }
            brush.tiles(ink.roof, CGRect(x: 64, y: 60, width: 160, height: 12), inset: 9, eave: 3)
            hrelyu(brush)
        }

        private static func hrelyu(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, stone = brush.dim(brush.sand, 0.16)
            brush.block(stone, 84, 46, 27, 84)
            for center in [90.0, 97.5, 105] {
                brush.arch(brush.dim(stone, center > 100 ? 0.44 : 0.26), center, 110, 5, 56)
            }
            for (left, top, wide) in [
                (86.0, 114.0, 6.0), (95, 117, 7), (88, 121, 5), (98, 124, 6), (92, 111.6, 4), (103, 113, 6),
            ] { brush.box(brush.dim(stone, 0.3), left, top, wide, 1.1) }
            for top in [66.0, 86] { brush.box(ink.deep, 96.4, top, 2.2, 6) }
            brush.box(brush.lit(stone, 0.4), 82.6, 44.6, 29.8, 2.4)
            brush.merlons(stone, 82.6, 45, 29.8, count: 5)
        }

        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), band = brush.dim(ink.roof, 0.3)
            brush.block(ink.pale, 128, 78, 90, 22)
            for top in [80.4, 85.2, 90, 94.8] {
                brush.box(band, 128, top, 56, 2.2)
                brush.box(brush.shade(band), 184, top, 34, 2.2)
            }
            for (center, wide, base, tall) in [(144.0, 13.0, 78.0, 11.0), (202, 13, 78, 11), (173, 20, 74, 18)] {
                dome(brush, center, CGSize(width: wide, height: tall), base)
            }
            brush.shape(brush.dim(ink.stone, 0.2), [(122, 101), (130, 94.4), (216, 94.4), (224, 101)])
            brush.box(ink.pale, 122, 101, 102, 2.2)
            brush.block(ink.pale, 124, 103, 98, 27)
            for index in 0..<5 { portico(brush, 134.6 + Double(index) * 19) }
            brush.tree(118, 129.4, 13, 21)
            brush.shrub(64, 129.6, 17, 8)
            context.ground(ink)
        }

        private static func dome(_ brush: NativeEasternEuropeBrush, _ center: Double, _ size: CGSize, _ base: Double) {
            let ink = brush.ink, band = brush.dim(ink.roof, 0.3)
            let left = center - size.width / 2, top = base - size.height
            brush.block(ink.pale, left, top, size.width, size.height)
            for part in [0.2, 0.52, 0.82] { brush.box(band, left, top + size.height * part, size.width, 1.4) }
            for index in 0..<4 {
                let place = left + size.width * (0.14 + 0.24 * Double(index))
                brush.arch(ink.deep, place, base - 1.4, size.width * 0.13, size.height * 0.72)
            }
            brush.box(ink.stone, left - 1.6, top - 1, size.width + 3.2, 1.8)
            brush.context.dome(center, base: top - 1, width: size.width + 2, height: size.width * 0.62, ink.ridge)
            brush.shape(
                brush.lit(ink.ridge, 0.24),
                [
                    (left + 1, top - 2), (left + size.width * 0.16, top - size.width * 0.34),
                    (center - 1, top - size.width * 0.58), (left + size.width * 0.32, top - 2),
                ])
            brush.cross(center, top - size.width * 0.6, size.width * 0.44)
        }

        private static func portico(_ brush: NativeEasternEuropeBrush, _ center: Double) {
            let ink = brush.ink, band = brush.dim(ink.roof, 0.3)
            brush.arch(ink.pale, center, 130, 17, 25)
            for index in 0..<13 where index % 2 == 0 {
                let low = Double(index) * 180 / 13, high = low + 180 / 13
                brush.shape(
                    band,
                    [(low, 8.2), (high, 8.2), (high, 5.4), (low, 5.4)].map { angle, reach in
                        (center + reach * cos(angle * .pi / 180), 113.4 - reach * sin(angle * .pi / 180))
                    })
            }
            brush.arch(ink.deep, center, 130, 10.8, 22)
            brush.arch(ink.ridge, center + 0.8, 130, 6, 14)
            for side in [-7.0, 7] {
                brush.box(brush.dim(ink.stone, side > 0 ? 0.14 : 0), center + side - 1.3, 115, 2.6, 15)
                brush.box(ink.pale, center + side - 2, 113.4, 4, 2)
            }
        }

        static func swallows(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2)
            for (index, spot) in [(0.0, 0.0, 1.0), (-24, 17, 0.84), (8, 28, 0.74)].enumerated() {
                let phase = travel * 26 + Double(index) * 1.3, flap = sin(phase) * 0.8 + 0.25
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(30 + spot.0 * 0.8 + 34 * travel, 106 + spot.1 * 0.7 - 80 * climb, scale: spot.2)
                    .turned(-18 * (1 - travel), (0, 0))
                swallow(brush, flap)
            }
        }

        private static func swallow(_ brush: NativeEasternEuropeBrush, _ flap: Double) {
            let ink = brush.ink, coat = ink.ridge.mix(with: ink.deep, by: 0.4)
            brush.shape(
                ink.ridge, [(3.4, -1), (1, -3 - 6 * flap), (-5, -6 - 11 * flap), (-1.4, -2 - 5 * flap), (-2.4, 0)])
            brush.shape(coat, [(-5, -0.8), (-18, -3.4), (-9, 0), (-17, 3), (-5, 1.4)])
            brush.blob(coat, [(-7, 0), (-2, -2.6), (4, -3), (8.4, -2.2), (9.6, -0.6), (6, 0.8), (-2, 1.4)])
            brush.blob(ink.pale, [(-6, 0.7), (0, 0.4), (6, 0.2), (4, 1.8), (-1, 2.4)])
            brush.blob(ink.roof, [(5.6, -0.6), (9.2, -0.9), (8, 0.9), (5.6, 1)])
            brush.shape(coat, [(9, -1.8), (11.2, -0.8), (9, -0.5)])
            brush.shape(
                coat, [(4.4, -1), (3, 3 - 8 * flap), (-6, 1 - 17 * flap), (0, 2 - 6 * flap), (-2.4, 0.6)])
        }
    }
#endif
