#if os(iOS)
    import SwiftUI

    enum NativeKyrgyzstanScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), far = ink.haze
            brush.peak(NativeEasternEuropePeak(apex: (118, 38), left: 56, right: 176, base: 126, snow: 0.34, tint: far))
            brush.peak(NativeEasternEuropePeak(apex: (208, 26), left: 140, right: 280, base: 126, snow: 0.4, tint: far))
            brush.peak(NativeEasternEuropePeak(apex: (164, 13), left: 86, right: 244, base: 126, snow: 0.42))
            brush.peak(NativeEasternEuropePeak(apex: (86, 66), left: 34, right: 142, base: 126, snow: 0.18))
            brush.land(brush.dim(ink.slope, 0.3), [(46, 131), (74, 106), (108, 96), (150, 90), (190, 86), (221, 80)])
        }

        static let pasture: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.dim(ink.leaf, 0.26), [(130, 118), (150, 104), (180, 94), (221, 86)])
            for (center, base, tall) in [
                (142.0, 110.0, 21.0), (150, 107, 28), (160, 104, 24), (171, 100, 33), (182, 98, 26), (193, 96, 34),
                (204, 94, 28), (215, 92, 36),
            ] { brush.fir(center, base, tall * 0.4, tall) }
            brush.shape(ink.mid, [(44, 120), (58, 107), (140, 107), (152, 120), (140, 126)])
            brush.shape(ink.slope, [(56.4, 108.4), (58, 107), (140, 107), (141, 108.4)])
            brush.ripples([(66, 111, 14), (98, 110, 16)])
            brush.land(
                brush.lit(ink.leaf, 0.16), [(14, 131), (44, 121), (80, 115.4), (120, 114), (170, 112), (221, 110)])
            yurt(brush.moved(122, 119, scale: 0.68), ink.stone)
            yurt(brush.moved(182, 126, scale: 1.12), ink.pale)
        }

        private static func yurt(_ brush: NativeEasternEuropeBrush, _ felt: Color) {
            let ink = brush.ink
            func dome(_ part: Double) -> [(Double, Double)] {
                (0...8).map { step in
                    let rise = Double(step) / 8
                    return (part * (24.6 - 18 * pow(rise, 1.35)), -16.6 - 17.4 * sin(rise * .pi / 2))
                }
            }
            brush.drum(felt, (0, 0), 46, 17)
            brush.shape(felt, dome(-1) + dome(1).reversed())
            brush.shape(brush.dim(felt, 0.14), dome(0.28) + dome(1).reversed())
            brush.shape(brush.dim(felt, 0.27), dome(0.68) + dome(1).reversed())
            for part in [-0.72, -0.4, 0.0, 0.4, 0.72] { brush.line(ink.roof, 1, dome(part)) }
            brush.band(ink.roof, (0, -18.6), 47.6, 5, sag: 1.2)
            for index in 0..<9 where index != 4 {
                let center = -20 + Double(index) * 5, sag = 1.2 * sqrt(max(0, 1 - pow(center / 24, 2)))
                brush.shape(
                    ink.pale,
                    [
                        (center, -18.2 + sag), (center + 1.5, -16.2 + sag), (center, -14.2 + sag),
                        (center - 1.5, -16.2 + sag),
                    ])
            }
            for top in [-10.0, -5] { brush.band(ink.mid, (0, top), 46.4, 1, sag: 1.2) }
            brush.box(ink.roof, -7, -17, 14, 18)
            brush.box(ink.accent, -5.2, -15.2, 10.4, 16.2)
            brush.box(brush.shade(ink.accent), -0.5, -15.2, 1, 16.2)
            for side in [-2.8, 2.8] {
                for top in [-11.4, -4.4] {
                    brush.shape(ink.pale, [(side, top - 2.4), (side + 1.5, top), (side, top + 2.4), (side - 1.5, top)])
                }
            }
            brush.oval(ink.ridge, -7.4, -36.6, 14.8, 4.6)
            brush.line(ink.pale, 0.8, [(-5, -35.6), (5, -33)])
            brush.line(ink.pale, 0.8, [(-5, -33), (5, -35.6)])
        }

        static let yurts: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.leaf, [(20, 131), (60, 126.6), (110, 125.4), (170, 127), (221, 125)])
            for (left, top) in [(56.0, 126.0), (88, 124), (134, 125), (148, 128), (212, 126), (104, 127.6)] {
                brush.line(ink.pale, 0.8, [(left, top), (left, top - 2)])
                brush.oval(ink.accent, left - 0.9, top - 3.4, 1.8, 1.8)
            }
            for left in [70.0, 118, 206] {
                for lean in [-1.4, 0, 1.4] { brush.line(ink.leaf, 0.9, [(left, 127), (left + lean, 123)]) }
            }
            context.ground(ink)
        }

        static func horses(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, place) in [(-15.0, -5.0, 0.6), (30.0, -7.0, 0.6), (5.0, 0.0, 0.9)].enumerated() {
                let phase = travel * 30 + Double(index) * 1.7, coat = [ink.ridge, ink.pale, ink.accent][index]
                NativeEasternEuropeBrush(context, ink)
                    .moved(27 + 30 * travel + place.0, 128 + place.1 - abs(sin(phase * 0.5)) * 1.6, scale: place.2)
                    .horse(coat, index == 1 ? ink.stone : ink.deep, phase: phase, reach: 4.4)
            }
        }
    }
#endif
