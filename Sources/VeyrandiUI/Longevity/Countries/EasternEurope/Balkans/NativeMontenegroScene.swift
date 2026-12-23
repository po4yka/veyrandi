#if os(iOS)
    import SwiftUI

    enum NativeMontenegroScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(
                NativeEasternEuropePeak(apex: (120, 32), left: 64, right: 178, base: 126, snow: 0.16, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (164, 20), left: 92, right: 238, base: 126, snow: 0.22, tint: ink.haze))
            brush.peak(NativeEasternEuropePeak(apex: (208, 34), left: 150, right: 280, base: 126, snow: 0.14))
            let wood = ink.leaf.mix(with: ink.slope, by: 0.5)
            brush.land(wood, [(60, 131), (84, 92), (106, 82), (136, 92), (170, 84), (221, 70)])
            brush.land(brush.dim(wood, 0.2), [(80, 131), (104, 108), (130, 104), (160, 100), (221, 88)])
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.lit(brush.sand, 0.2)
            let river = ink.mid.mix(with: ink.leaf, by: 0.4)
            brush.shape(river, [(98, 131), (108, 114), (124, 106), (132, 106), (130, 114), (142, 131)])
            brush.shape(brush.lit(river, 0.36), [(110, 131), (115, 118), (125, 110), (121, 120), (122, 131)])
            for (center, top, base) in [(149.0, 66.0, 122.0), (175, 66, 118), (201, 66, 112)] {
                brush.shape(stone, [(center - 2.6, top), (center + 2.6, top), (center + 5, base), (center - 5, base)])
                brush.shape(
                    brush.dim(stone, 0.3),
                    [(center + 0.8, top), (center + 2.6, top), (center + 5, base), (center + 1.4, base)])
            }
            for center in [162.0, 188, 214] { span(brush, CGRect(x: center - 11, y: 70, width: 22, height: 24), 3, 3) }
            span(brush, CGRect(x: 78, y: 69.4, width: 68, height: 50), 8, 5)
            brush.box(stone, 54, 63.4, 168, 4)
            brush.box(brush.dim(stone, 0.34), 54, 67.4, 168, 1.4)
            for index in 0..<28 { brush.box(brush.dim(stone, 0.16), 56 + Double(index) * 6, 59.6, 1.2, 4) }
            brush.box(brush.lit(stone, 0.4), 54, 58.6, 168, 1.4)
        }

        private static func span(_ brush: NativeEasternEuropeBrush, _ frame: CGRect, _ posts: Int, _ thick: Double) {
            let stone = brush.lit(brush.sand, 0.2), center = CGPoint(x: frame.midX, y: frame.maxY)
            let wide = frame.width / 2, tall = frame.height
            for index in 0..<posts {
                let part = (Double(index) + 0.5) / Double(posts) * 2 - 1
                let top = frame.maxY - tall * sqrt(max(0, 1 - part * part)) + 1.6
                if top - frame.minY > 3 {
                    brush.box(brush.dim(stone, 0.12), frame.midX + part * wide - 1.1, 66, 2.2, top - 65)
                }
            }
            let outer = NativeEasternEuropeBrush.arc(center, CGSize(width: wide, height: tall), from: 180, to: 0)
            let inner = NativeEasternEuropeBrush.arc(
                center, CGSize(width: wide - thick, height: tall - thick * 0.8), from: 0, to: 180)
            brush.shape(stone, outer + inner)
            let under = NativeEasternEuropeBrush.arc(
                center, CGSize(width: wide - thick + 1.4, height: tall - thick * 0.8 + 1.2), from: 180, to: 0)
            brush.shape(brush.dim(stone, 0.4), under + inner)
        }

        static let canyon: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), rock = brush.dim(brush.sand, 0.26)
            brush.shape(
                rock,
                [
                    (22, 131), (34, 112), (40, 96), (50, 84), (53, 67), (72, 67), (80, 84), (86, 104), (98, 118),
                    (106, 131),
                ])
            brush.shape(brush.lit(rock, 0.34), [(40, 96), (50, 84), (53, 67), (64, 67), (60, 84), (52, 96), (48, 112)])
            brush.shape(
                brush.dim(rock, 0.3),
                [(72, 67), (80, 84), (86, 104), (98, 118), (106, 131), (84, 131), (74, 108), (68, 86)])
            for crack in [
                [(62.0, 74.0), (60, 88), (66, 100)], [(52, 100), (56, 112), (52, 122)], [(74, 90), (78, 104)],
            ] {
                brush.line(brush.dim(rock, 0.46), 0.9, crack)
            }
            brush.shape(rock, [(134, 131), (146, 120), (172, 114), (200, 106), (221, 98), (221, 131)])
            brush.shape(
                brush.lit(rock, 0.34),
                [(146, 120), (172, 114), (200, 106), (221, 98), (221, 103), (196, 112), (168, 119)])
            brush.land(brush.dim(ink.leaf, 0.3), [(20, 131), (40, 121), (70, 118), (92, 122), (104, 131)])
            brush.land(brush.dim(ink.leaf, 0.3), [(138, 131), (156, 123), (190, 117), (221, 111)])
            for (center, base, tall) in [
                (40.0, 124.0, 18.0), (50, 123, 25), (61, 122, 31), (73, 123, 26), (84, 126, 21), (152, 126, 20),
                (163, 124, 28), (175, 122, 24), (187, 121, 33), (199, 119, 27), (212, 118, 36),
            ] { brush.fir(center, base, tall * 0.5, tall) }
            for (left, base) in [(66.0, 129.6), (90, 130), (144, 130), (200, 129)] { brush.shrub(left, base, 14, 6) }
            context.ground(ink)
        }

        static func car(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(56 + 60 * travel, 63.4 + sin(travel * 44) * 0.2, scale: 1.14)
            for post in [8.4, 19] { brush.line(ink.deep, 0.9, [(post, -15), (post, -18.6)]) }
            brush.blob(
                ink.leaf,
                [(-3, -21.4), (5, -20.6), (14, -20.4), (23, -20.6), (32, -21.8), (24, -17.8), (14, -17.2), (4, -17.8)])
            brush.line(ink.pale, 0.9, [(2, -19.2), (14, -18.8), (27, -19.4)])
            brush.shape(ink.pale, [(2.4, -9.6), (5.4, -15.8), (20.4, -15.8), (26.8, -9.6)])
            brush.shape(ink.deep, [(5, -10), (7.2, -14.4), (12.2, -14.4), (12.2, -10)])
            brush.shape(ink.deep, [(13.6, -10), (13.6, -14.4), (19.6, -14.4), (24, -10)])
            brush.shape(
                ink.accent,
                [(0, -2.6), (0, -8.4), (1.8, -10.2), (26, -10.2), (33, -8.8), (35, -6.8), (35.2, -2.6)])
            brush.box(brush.shade(ink.accent), 0, -4.6, 35.2, 2)
            brush.line(brush.shade(ink.accent), 0.8, [(12.9, -10), (12.9, -4.6)])
            brush.line(ink.deep, 0.8, [(9, -8.2), (11, -8.2)])
            brush.oval(ink.pale, 32, -8.4, 2.4, 2.4)
            brush.box(ink.stone, 33.4, -4.4, 2.8, 1.4)
            brush.box(ink.roof, 0, -7.8, 1.4, 2)
            for center in [7.4, 27.4] {
                brush.oval(brush.shade(ink.accent), center - 4, -7.4, 8, 6)
                brush.roller(center, 0, 3.2, travel * 19)
            }
        }
    }
#endif
