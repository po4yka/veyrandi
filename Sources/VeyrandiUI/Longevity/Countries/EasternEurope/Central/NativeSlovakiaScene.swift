#if os(iOS)
    import SwiftUI

    enum NativeSlovakiaScene {
        static let tatras: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = ink.slope
            brush.peak(
                NativeEasternEuropePeak(apex: (86, 58), left: 34, right: 138, base: 120, snow: 0.26, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (204, 36), left: 144, right: 268, base: 120, snow: 0.3, tint: ink.haze))
            brush.shape(
                stone,
                [
                    (50, 120), (72, 98), (90, 84), (104, 66), (114, 54), (120, 40), (128, 29), (133, 18), (141, 13),
                    (149, 19), (156, 31), (166, 40), (178, 56), (196, 68), (221, 88), (221, 120),
                ])
            brush.shape(
                brush.dim(stone, 0.26),
                [
                    (141, 13), (149, 19), (156, 31), (166, 40), (178, 56), (196, 68), (221, 88), (221, 120), (170, 120),
                    (156, 92), (160, 70), (148, 52), (150, 34),
                ])
            brush.shape(
                ink.pale,
                [
                    (133, 18), (141, 13), (145, 24), (150, 34), (148, 52), (143, 44), (138, 56), (133, 42), (126, 54),
                    (120, 50),
                    (114, 58), (114, 54), (120, 40), (128, 29),
                ])
            brush.shape(
                brush.dim(ink.stone, 0.08),
                [
                    (141, 13), (149, 19), (156, 31), (166, 40), (170, 45.4), (163, 48), (158, 42), (154, 50), (150, 34),
                    (145, 24),
                ])
            woods(brush)
        }

        private static func woods(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, stone = ink.slope
            for streak in [
                [(110.0, 72.0), (104, 84), (108, 90)], [(130, 66), (124, 80), (129, 88)], [(176, 66), (182, 78)],
            ] {
                brush.line(brush.lit(stone, 0.6), 1.2, streak)
            }
            let wood = ink.leaf.mix(with: ink.slope, by: 0.34)
            brush.land(wood, [(34, 131), (62, 108), (100, 98), (150, 94), (221, 88)])
            for (center, base) in [
                (66.0, 110.0), (76, 106), (86, 104), (97, 101), (112, 100), (164, 98), (186, 95), (217, 92),
            ] {
                brush.fir(center, base, 10, 19, brush.dim(ink.leaf, 0.12))
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.lit(ink.leaf, 0.14), [(24, 131), (50, 116), (96, 110), (150, 108), (221, 106)])
            brush.fir(82, 113, 15, 31)
            brush.fir(140, 111, 16, 36)
            cottage(brush.moved(92, 113, scale: 0.92))
            cottage(brush.moved(182, 113, scale: 1.02))
            cottage(brush.moved(133, 115, scale: 1.16))
            brush.tree(74, 116, 13, 18)
            for (left, wide) in [(84.0, 11.0), (126, 9), (177, 10)] { brush.shrub(left, 116, wide, 5) }
            for index in 0..<8 {
                let left = 60 + Double(index) * 4.4
                if index < 3 { brush.box(brush.sand, left, 112, 1.2, 5) }
            }
        }

        private static func cottage(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wood = brush.dim(ink.roof, 0.62), shingle = ink.ridge
            brush.box(ink.stone, 0, -2.4, 36, 3)
            brush.block(wood, 0, -19, 36, 17)
            brush.shape(shingle, [(-4, -18), (15.6, -41), (20.4, -41), (40, -18)])
            brush.shape(brush.shade(shingle), [(26, -18), (18.6, -41), (20.4, -41), (40, -18)])
            brush.shape(wood, [(2, -18), (18, -37), (34, -18)])
            brush.shape(shingle, [(-2.4, -17), (0, -20.4), (36, -20.4), (38.4, -17)])
            brush.shape(ink.pale, [(18, -36), (19.6, -34), (18, -32), (16.4, -34)])
            func chain(_ start: Double, _ end: Double, _ top: Double) {
                let count = Int((end - start) / 1.6)
                let points: [(Double, Double)] = (0...count).map { step in
                    (start + (end - start) * Double(step) / Double(count), top + (step % 2 == 0 ? 0 : 1.8))
                }
                brush.line(ink.pale, 0.8, points)
            }
            chain(12, 24, -30)
            chain(6, 30, -23.4)
            chain(1.6, 34.4, -15.8)
            chain(1.6, 34.4, -5.4)
            for left in [6.4, 25.4] {
                brush.box(ink.pale, left - 1, -12.8, 6.2, 6.2)
                brush.box(ink.deep, left, -11.8, 4.2, 4.2)
                brush.box(ink.pale, left + 1.7, -11.8, 0.8, 4.2)
            }
            for left in [2.6, 13.8, 22.2, 33.4] {
                brush.shape(ink.pale, [(left, -12.4), (left + 1.5, -9.8), (left, -7.2), (left - 1.5, -9.8)])
            }
            brush.box(brush.dim(ink.accent, 0.2), 15.6, -12.4, 5, 10.4)
            brush.box(ink.pale, 15.6, -13.4, 5, 1)
            brush.box(ink.pale, 16, -28, 4, 3.6)
            brush.box(ink.deep, 16.8, -27.4, 2.4, 2.4)
        }

        static let track: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(brush.dim(ink.leaf, 0.2), [(18, 131), (34, 117.4), (221, 115), (221, 131)])
            for (left, top) in [(66.0, 120.0), (88, 122), (118, 119.6), (152, 121.6), (184, 119.4), (208, 121)] {
                brush.line(ink.leaf, 0.9, [(left, top + 1.6), (left, top - 1)])
                brush.oval(ink.pale, left - 1, top - 2.6, 2, 2)
            }
            brush.shape(brush.sand, [(20, 130), (28, 126.8), (221, 126.8), (221, 130)])
            for left in stride(from: 31.0, to: 221, by: 6.4) {
                brush.box(brush.dim(ink.roof, 0.5), left, 127.2, 3.4, 1.4)
            }
            brush.box(ink.deep, 28, 126.2, 193, 1)
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(18 + 54 * travel, 126.4), turn = travel * 22
            brush.line(ink.deep, 0.9, [(17, -17), (12.6, -21), (20, -24.6)])
            brush.line(ink.deep, 1.1, [(15, -24.6), (25, -24.6)])
            brush.box(ink.deep, 0, -3.6, 49, 1.6)
            brush.shape(ink.ridge, [(-1, -15.2), (2, -17.4), (47, -17.4), (50, -15.2)])
            brush.box(ink.pale, 8, -18.8, 33, 1.6)
            brush.shape(ink.pale, [(0, -15.4), (49, -15.4), (49.6, -8.6), (-0.6, -8.6)])
            brush.shape(ink.accent, [(-0.6, -9), (49.6, -9), (49.6, -3.2), (-0.6, -3.2)])
            brush.box(brush.shade(ink.accent), -0.6, -4.4, 50.2, 1.4)
            brush.box(ink.deep, 1, -14, 4, 4.4)
            for index in 0..<7 { brush.box(ink.deep, 10 + Double(index) * 4.4, -14, 3.4, 4.4) }
            brush.box(ink.deep, 44, -14, 4.6, 4.4)
            for left in [6.4, 41] {
                brush.box(brush.shade(ink.accent), left, -14.4, 2.2, 11)
                brush.box(ink.pale, left + 0.5, -13.4, 1.2, 4)
            }
            brush.oval(ink.pale, 47.4, -7.4, 2.2, 2.2)
            brush.box(ink.pale, 9, -7, 31, 0.9)
            for center in [7.0, 13, 36, 42] { brush.roller(center, 0, 2.1, turn) }
        }
    }
#endif
