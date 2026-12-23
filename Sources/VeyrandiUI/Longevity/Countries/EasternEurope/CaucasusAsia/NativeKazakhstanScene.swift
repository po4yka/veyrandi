#if os(iOS)
    import SwiftUI

    enum NativeKazakhstanScene {
        private static func clay(_ ink: NativeCountryInk) -> Color { ink.roof.mix(with: ink.accent, by: 0.2) }

        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (apex, left, right) in [((100.0, 52.0), 46.0, 150.0), ((134, 42), 84, 190), ((166, 46), 116, 226)] {
                brush.peak(
                    NativeEasternEuropePeak(apex: apex, left: left, right: right, base: 128, snow: 0.22, tint: ink.haze)
                )
            }
            let plateau = clay(ink).mix(with: ink.haze, by: 0.45)
            brush.land(plateau, [(34, 131), (56, 116), (76, 98), (100, 92), (150, 90), (221, 78)])
            brush.land(brush.dim(plateau, 0.14), [(60, 131), (86, 108), (120, 102), (170, 98), (221, 92)])
        }

        static let canyon: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), color = clay(ink)
            butte(brush, CGRect(x: 114, y: 60, width: 24, height: 62), 4)
            butte(brush, CGRect(x: 158, y: 48, width: 26, height: 72), 9)
            butte(brush, CGRect(x: 74, y: 88, width: 17, height: 36), 2)
            butte(brush, CGRect(x: 92, y: 74, width: 21, height: 50), 7)
            butte(brush, CGRect(x: 134, y: 38, width: 27, height: 84), 5)
            butte(brush, CGRect(x: 180, y: 22, width: 44, height: 100), 3)
            for (left, wide, tall) in [(64.0, 36.0, 12.0), (92, 40, 15), (126, 46, 17), (168, 56, 20)] {
                let base = 123.0
                brush.shape(
                    brush.lit(color, 0.2), [(left, base), (left + wide * 0.44, base - tall), (left + wide, base)])
                brush.shape(
                    brush.dim(color, 0.2),
                    [(left + wide * 0.44, base - tall), (left + wide, base), (left + wide * 0.5, base)])
            }
        }

        private static func butte(_ brush: NativeEasternEuropeBrush, _ frame: CGRect, _ seed: Int) {
            let color = clay(brush.ink), steps = [6.0, 9, 4, 11, 5, 8, 12, 5, 9, 7]
            var top = frame.minY, row = 0
            while top < frame.maxY {
                let tall = steps[(row * 3 + seed) % steps.count], base = min(top + tall, frame.maxY) + 0.2
                let crest = row == 0 ? 0.16 : row == 1 ? 0.05 : 0, flare = 0.13 * (top - frame.minY) / frame.height
                let jut = 0.045 * sin(Double(row * 2 + seed)), inset = frame.width * (crest - flare + jut)
                let left = frame.minX + inset, right = frame.maxX - frame.width * (crest - flare - jut * 0.7)
                let split = left + (right - left) * (0.6 + jut)
                let tint = [brush.lit(color, 0.14), color, brush.dim(color, 0.1)][(row + seed) % 3]
                brush.shape(
                    tint, [(left, base), (left + 0.3, top + 1.6), (left + 1.8, top), (split, top), (split, base)])
                brush.shape(
                    brush.dim(tint, 0.3),
                    [(split, top), (right - 1.8, top), (right - 0.3, top + 1.6), (right, base), (split, base)])
                if (row + seed) % 2 == 0 {
                    brush.box(brush.dim(color, 0.4), left + 0.6, base - 1, right - left - 1.2, 0.9)
                }
                top += tall
                row += 1
            }
            for (part, start, end) in [(0.3, 0.2, 0.52), (0.46, 0.44, 0.86)] {
                let place = frame.minX + frame.width * part
                brush.shape(
                    brush.dim(color, 0.36),
                    [
                        (place, frame.minY + frame.height * start),
                        (place + 1.7, frame.minY + frame.height * (start + 0.06)),
                        (place + 1, frame.minY + frame.height * end),
                        (place - 0.7, frame.minY + frame.height * (end - 0.1)),
                    ])
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), color = clay(ink)
            brush.land(brush.lit(color, 0.1), [(26, 131), (52, 124), (90, 120.6), (140, 120), (221, 118.6)])
            brush.shape(
                ink.mid.mix(with: ink.leaf, by: 0.3),
                [(54, 131), (80, 126), (120, 125), (160, 122.6), (221, 121.4), (221, 126), (170, 127), (130, 131)])
            brush.ripples([(94, 127, 13), (138, 125.4, 14), (184, 123.6, 15)])
            for (left, wide, tall) in [(56.0, 10.0, 4.0), (120, 12, 5), (174, 14, 5)] {
                brush.boulder(brush.dim(color, 0.2), left, 126, wide, tall)
            }
            for (center, base, tall) in [
                (68.0, 124.0, 17.0), (82, 123.6, 22), (150, 121.6, 18), (199, 121, 23), (212, 121.6, 18),
            ] {
                brush.tree(center, base, tall * 0.72, tall)
            }
            brush.shrub(92, 124, 13, 6)
            brush.shrub(160, 122.4, 12, 5)
            brush.land(brush.dim(color, 0.16), [(130, 131), (160, 128), (221, 126)])
            brush.shrub(176, 129.6, 15, 6, ink.leaf.mix(with: brush.sand, by: 0.3))
            brush.shrub(202, 129.4, 13, 5, ink.leaf.mix(with: brush.sand, by: 0.3))
            context.ground(ink)
        }

        static func eagle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2), flap = sin(travel * 9 + 4.4) * 0.34 + 0.7
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(28 + 46 * travel, 110 - 76 * climb)
                .turned(-16 * (1 - travel) - 4, (0, 0))
            let coat = brush.dim(ink.roof, 0.52), light = ink.accent.mix(with: ink.pale, by: 0.16)
            brush.wing(
                NativeEasternEuropeWing(root: (6, -1), span: 22 * flap, chord: 10, sweep: 9),
                cover: brush.dim(coat, 0.3),
                flight: ink.deep)
            brush.shape(ink.deep, [(-6, -1.6), (-17, -4), (-18.4, -1), (-18, 2), (-16, 4), (-5, 2.4)])
            for top in [-2.0, 0.4] { brush.line(ink.stone, 0.9, [(-8, top * 0.6), (-15, top * 1.4)]) }
            brush.blob(coat, [(-10, 0.2), (-5, -3.4), (3, -4), (10, -3.6), (12, -0.6), (6, 2.8), (-2, 3.6), (-7, 2.8)])
            brush.line(ink.accent, 1.3, [(-3, 2.8), (-6.4, 4.4)])
            brush.blob(coat, [(7, -3.6), (10.4, -5.6), (14.4, -5.4), (16, -3.4), (14, -1.2), (9.6, 0)])
            brush.blob(light, [(6.6, -3.6), (9.4, -5.6), (13, -5.7), (11.4, -3.8), (8, -2)])
            brush.shape(ink.accent, [(15, -4.6), (17.8, -4.4), (19, -2.6), (18.4, -0.8), (17.4, -2.2), (15.2, -2.4)])
            brush.shape(ink.deep, [(17.6, -4.2), (19, -2.6), (18.4, -0.6), (17.4, -2.3)])
            brush.oval(ink.pale, 13, -4.5, 1.3, 1.3)
            brush.wing(
                NativeEasternEuropeWing(root: (5, -1.6), span: 26 * flap, chord: 12.4, sweep: -10), cover: coat,
                flight: ink.deep)
            let tip = NativeEasternEuropeWing(root: (5, -1.6), span: 26 * flap, chord: 12.4, sweep: -10)
            brush.line(light, 1.1, [(0.1, 0.42), (0.4, 0.3), (0.6, 0.12)].map(tip.point))
        }
    }
#endif
