#if os(iOS)
    import SwiftUI

    enum NativeKosovoScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(
                NativeEasternEuropePeak(apex: (98, 42), left: 40, right: 158, base: 124, snow: 0.26, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (206, 28), left: 140, right: 280, base: 124, snow: 0.3, tint: ink.haze))
            brush.peak(NativeEasternEuropePeak(apex: (150, 16), left: 82, right: 224, base: 124, snow: 0.28))
            let wood = ink.leaf.mix(with: ink.slope, by: 0.4)
            brush.land(wood, [(38, 131), (66, 108), (96, 98), (140, 94), (221, 84)])
            for (center, base, tall) in [
                (74.0, 108.0, 18.0), (84, 104, 22), (95, 102, 19), (106, 100, 24), (206, 92, 24), (217, 90, 28),
            ] {
                brush.fir(center, base, tall * 0.5, tall, brush.dim(ink.leaf, 0.12))
            }
        }

        static let meadow: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), straw = ink.accent.mix(with: ink.pale, by: 0.3)
            brush.land(brush.lit(ink.leaf, 0.2), [(24, 131), (54, 115), (90, 109), (140, 107), (221, 104)])
            for (left, base, size) in [(88.0, 109.0, 0.76), (103, 110, 0.96)] {
                let stack = brush.moved(left, base, scale: size)
                stack.line(ink.deep, 1, [(7, -10), (7, -22)])
                stack.blob(straw, [(0, 0), (0.6, -8), (4, -15), (7, -19), (10, -15), (13.4, -8), (14, 0), (7, 0.6)])
                stack.blob(brush.dim(straw, 0.24), [(8.4, 0), (9.4, -8), (8, -17.4), (10.4, -14), (13.4, -8), (14, 0)])
                for lean in [-3.0, 0, 2.4] {
                    stack.line(brush.dim(straw, 0.34), 0.8, [(5 + lean, -2), (6 + lean * 0.5, -9)])
                }
            }
            kulla(brush)
            let wall = brush.dim(brush.sand, 0.2)
            brush.shape(wall, [(118, 118), (118, 108), (136, 107), (136, 118)])
            brush.shape(wall, [(192, 118), (192, 106), (221, 105), (221, 118)])
            for (left, top) in [
                (120.0, 110.0), (127, 113), (121, 115), (195, 108), (204, 111), (213, 108.6), (197, 114), (209, 115),
            ] {
                brush.box(brush.dim(wall, 0.24), left, top, 5, 1)
            }
            for (left, wide) in [(117.0, 19.6), (191.4, 30)] { brush.box(brush.lit(wall, 0.4), left, 105.4, wide, 1.8) }
            brush.tree(212, 118, 19, 30)
        }

        private static func kulla(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, stone = brush.lit(brush.sand, 0.24), wood = brush.dim(ink.roof, 0.42)
            brush.block(stone, 134, 48, 60, 70)
            for (left, top) in [
                (137.0, 56.0), (150, 72), (168, 74), (139, 84), (159, 88), (176, 90), (144, 98), (168, 102), (138, 110),
                (181, 80), (185, 104), (155, 112), (184, 62),
            ] { brush.box(brush.dim(stone, 0.2), left, top, 6, 1.1) }
            for index in 0..<8 {
                let top = 50 + Double(index) * 8.4, wide = index % 2 == 0 ? 5.6 : 3.8
                brush.box(brush.lit(stone, 0.6), 134, top, wide, 4.2)
                brush.box(brush.lit(stone, 0.2), 194 - wide, top, wide, 4.2)
            }
            for index in 0..<5 {
                let center = 146.6 + Double(index) * 8.8
                brush.arch(brush.lit(stone, 0.6), center, 67, 7.4, 13)
                brush.arch(ink.deep, center, 66.4, 5, 11)
                brush.box(wood, center - 2.6, 62.6, 5.2, 1)
                brush.box(wood, center - 0.4, 56.6, 0.8, 10)
            }
            brush.box(brush.lit(stone, 0.6), 134, 69, 60, 1.6)
            for (left, top) in [(144.0, 78.0), (164, 78), (182, 78), (146, 94), (183, 94)] {
                brush.box(brush.lit(stone, 0.6), left - 1, top - 1, 4.6, 7.4)
                brush.box(ink.deep, left, top, 2.6, 5.4)
            }
            brush.arch(brush.lit(stone, 0.6), 165, 118, 14, 18)
            brush.arch(wood, 165, 118, 10.4, 15.6)
            brush.line(brush.shade(wood), 0.9, [(165, 103), (165, 118)])
            brush.oval(ink.accent, 166.4, 110, 1.3, 1.3)
            brush.block(stone, 178, 23, 6, 16)
            brush.shape(ink.roof, [(177, 23.6), (181, 19), (185, 23.6)])
            brush.tiles(ink.roof, CGRect(x: 134, y: 29, width: 60, height: 19), inset: 17, eave: 5)
            brush.box(wood, 131, 47.6, 66, 1.6)
        }

        static let yard: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), wood = brush.dim(ink.roof, 0.34)
            brush.land(ink.leaf, [(14, 131), (48, 120), (90, 117), (140, 117.6), (221, 116)])
            brush.shape(brush.sand, [(158, 118), (172, 118), (180, 124), (190, 130), (146, 130), (154, 123)])
            for left in stride(from: 194.0, to: 221, by: 7) { brush.box(wood, left, 114, 1.6, 12) }
            for top in [116.4, 121] { brush.box(brush.lit(wood, 0.2), 191, top, 30, 1.4) }
            for (left, base, wide) in [(136.0, 121.0, 13.0), (178, 120, 11), (62, 121, 12)] {
                brush.shrub(left, base, wide, wide * 0.44)
            }
            for (left, top) in [(76.0, 123.0), (104, 121), (126, 125), (142, 127), (196, 128), (210, 127.6)] {
                brush.line(brush.dim(ink.leaf, 0.3), 0.9, [(left, top + 2), (left, top - 0.4)])
                brush.oval(ink.pale, left - 1, top - 2, 2, 2)
            }
            context.ground(ink)
        }

        static func sheep(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let herd = [(-10.0, -5.6, 0.92, 1.9), (46.0, -6.0, 0.88, 0.7), (11.0, 0.0, 1.2, 0.0)]
            for (index, place) in herd.enumerated() {
                let brush = NativeEasternEuropeBrush(context, ink).moved(
                    22 + 36 * travel + place.0, 128.4 + place.1, scale: place.2)
                ewe(brush, travel * 26 + place.3, index == 1 ? brush.dim(ink.roof, 0.46) : ink.pale)
            }
        }

        private static func ewe(_ brush: NativeEasternEuropeBrush, _ phase: Double, _ fleece: Color) {
            let ink = brush.ink
            for (hip, lag, near) in [(4.4, 3.4, false), (13, 0.4, false), (3.4, 0.0, true), (14.4, 3.14, true)] {
                let swing = sin(phase + lag) * 2, lift = max(0, cos(phase + lag)) * 1.2
                brush.limb(
                    near ? ink.ridge : ink.deep, 1.5, [(hip, -6), (hip + swing * 0.5, -3), (hip + swing, -0.6 - lift)])
            }
            brush.blob(brush.dim(fleece, 0.16), [(-1.4, -9), (-3, -6.4), (-1.6, -4.4), (0.6, -6)])
            brush.blob(
                fleece,
                [
                    (-0.4, -8), (1, -12), (4.6, -13.6), (8.4, -13.8), (12.4, -13.6), (16, -12), (17.4, -8.4), (15, -5),
                    (9, -4.4), (3, -4.6),
                ])
            brush.blob(
                brush.dim(fleece, 0.2),
                [(0.6, -6.6), (6, -7), (12, -6.8), (16.6, -7.4), (14.6, -4.8), (9, -4.4), (3, -4.6)])
            brush.oval(brush.lit(fleece, 0.3), 4.6, -12.2, 7, 2)
            let nod = sin(phase * 0.5) * 0.7
            brush.blob(
                ink.ridge,
                [
                    (15, -12 + nod), (17.6, -14.6 + nod), (20.4, -13 + nod), (22.6, -9.6 + nod), (20.6, -8.6 + nod),
                    (17, -9.4 + nod),
                ])
            brush.shape(ink.ridge, [(16.8, -13.4 + nod), (13.4, -12.8 + nod), (16.4, -11.6 + nod)])
            brush.blob(fleece, [(14.8, -13 + nod), (17, -15.6 + nod), (19.4, -14.2 + nod), (17.4, -12.6 + nod)])
            brush.oval(ink.pale, 19, -12.4 + nod, 1, 1)
        }
    }
#endif
